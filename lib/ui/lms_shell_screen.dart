import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/app_config.dart';
import '../core/app_strings.dart';
import '../core/download_assembler.dart';
import '../core/download_store.dart';
import '../core/lms_shell_controller.dart';
import '../core/url_policy.dart';
import '../core/web_session_store.dart';
import '../web/lms_bridge_script.dart';
import 'brand.dart';
import 'brand_splash_view.dart';
import 'download_banner.dart';
import 'error_view.dart';

/// Основной экран: WebView с действующей LMS и нативная оболочка вокруг неё.
///
/// Внутри приложения открываются только страницы lms.school-fortuna.ru.
/// Внешние HTTPS-ссылки уходят в системный браузер; материалы скачиваются
/// через JS-мост в приватный каталог приложения и открываются системным
/// просмотрщиком. При сетевой ошибке показывается нативный экран повтора.
class LmsShellScreen extends StatefulWidget {
  const LmsShellScreen({super.key});

  @override
  State<LmsShellScreen> createState() => _LmsShellScreenState();
}

class _LmsShellScreenState extends State<LmsShellScreen>
    with WidgetsBindingObserver {
  static const Duration _downloadTimeoutDuration = Duration(seconds: 90);

  final LmsShellController _shell = LmsShellController();
  final DownloadAssembler _assembler = DownloadAssembler();
  final DownloadStore _downloadStore = DownloadStore();
  final WebSessionStore _sessionStore = WebSessionStore();

  late final WebViewController _webViewController;

  bool _hasLoadedOnce = false;
  bool _openingExternal = false;
  String _suggestedDownloadName = 'material';
  String _currentMimeType = 'application/octet-stream';
  Timer? _downloadTimer;
  int _downloadCounter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'FortunaBridge',
        onMessageReceived: _onBridgeMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _handleNavigationRequest,
          onPageStarted: _handlePageStarted,
          onPageFinished: _handlePageFinished,
          onProgress: _shell.updateProgress,
          onWebResourceError: _handleResourceError,
        ),
      );
    // Ждём создания нативного WebView: его хранилище cookie инициализируется
    // после первого кадра и иначе может перезаписать восстановленную сессию.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_prepareAndLoad());
    });
  }

  Future<void> _prepareAndLoad() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await _sessionStore.restoreToWebView(AppConfig.lmsOrigin);
    if (!mounted) return;
    await _loadInitialPage();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_sessionStore.captureFromWebView(AppConfig.lmsOrigin));
    }
  }

  Future<void> _loadInitialPage() async {
    _shell.beginNavigation(AppConfig.lmsHomeUrl);
    try {
      await _webViewController.loadRequest(Uri.parse(AppConfig.lmsHomeUrl));
    } catch (_) {
      if (mounted) _shell.failNavigation(LmsLoadFailure.server);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _downloadTimer?.cancel();
    _assembler.clear();
    _shell.dispose();
    super.dispose();
  }

  Future<NavigationDecision> _handleNavigationRequest(
    NavigationRequest request,
  ) async {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    switch (UrlPolicy.classify(uri)) {
      case UrlAction.internal:
        return NavigationDecision.navigate;
      case UrlAction.download:
        _startDownload(uri);
        return NavigationDecision.prevent;
      case UrlAction.external:
        unawaited(_openExternal(uri));
        return NavigationDecision.prevent;
      case UrlAction.blocked:
        _showMessage(AppStrings.of(context).linkBlocked);
        return NavigationDecision.prevent;
    }
  }

  void _handlePageStarted(String url) {
    _shell.beginNavigation(url);
  }

  void _handlePageFinished(String url) {
    debugPrint('[FortunaSession] pageFinished path=${Uri.tryParse(url)?.path}');
    _shell.finishNavigation();
    if (!mounted || _shell.failure != null) return;
    if (!_hasLoadedOnce) {
      setState(() => _hasLoadedOnce = true);
    }
    unawaited(_injectBridge());
    unawaited(_sessionStore.captureFromWebView(AppConfig.lmsOrigin));
  }

  Future<void> _injectBridge() async {
    try {
      await _webViewController.runJavaScript(lmsBridgeScript);
    } catch (_) {
      // Страница останется доступной; без моста сработает fallback
      // через onNavigationRequest.
    }
  }

  void _handleResourceError(WebResourceError error) {
    if (!mounted) return;
    if (error.isForMainFrame == false) return;
    _shell.failNavigation(
      _isNetworkFailure(error) ? LmsLoadFailure.offline : LmsLoadFailure.server,
    );
  }

  bool _isNetworkFailure(WebResourceError error) {
    final type = error.errorType;
    if (type != null) {
      switch (type) {
        case WebResourceErrorType.hostLookup:
        case WebResourceErrorType.connect:
        case WebResourceErrorType.timeout:
        case WebResourceErrorType.io:
        case WebResourceErrorType.redirectLoop:
        case WebResourceErrorType.tooManyRequests:
          return true;
        default:
          break;
      }
    }
    // WKWebView может не отобразить NSURLError в errorType; коды iOS
    // стабильны: нет сети, тайм-аут, хост/соединение недоступны.
    const iosNetworkCodes = <int>{-1001, -1003, -1004, -1005, -1006, -1009};
    return iosNetworkCodes.contains(error.errorCode);
  }

  Future<void> _retry() async {
    final target = _shell.lastUrl;
    _assembler.clear();
    _downloadTimer?.cancel();
    _downloadTimer = null;
    _shell.clearDownload();
    _shell.beginNavigation(target);
    try {
      await _webViewController.loadRequest(Uri.parse(target));
    } catch (_) {
      if (mounted) _shell.failNavigation(LmsLoadFailure.server);
    }
  }

  Future<void> _openExternal(Uri uri) async {
    if (_openingExternal) return;
    _openingExternal = true;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    } finally {
      _openingExternal = false;
    }
    if (!opened && mounted) {
      _showMessage(AppStrings.of(context).linkOpenError);
    }
  }

  void _onBridgeMessage(JavaScriptMessage message) {
    if (!mounted) return;
    late final Object? decoded;
    try {
      decoded = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (decoded is! Map<String, dynamic>) return;
    final type = decoded['type'];
    switch (type) {
      case 'downloadRequest':
        final rawUrl = decoded['url'];
        final rawName = decoded['name'];
        if (rawUrl is! String) return;
        final uri = Uri.tryParse(rawUrl);
        if (uri == null || UrlPolicy.classify(uri) != UrlAction.download) {
          return;
        }
        _startDownload(uri, suggestedName: rawName is String ? rawName : null);
      case 'downloadStart':
        _onDownloadStart(decoded);
      case 'chunk':
        _onDownloadChunk(decoded);
      case 'done':
        final id = decoded['id'];
        if (id is String) unawaited(_finishDownload(id));
      case 'error':
        final id = decoded['id'];
        final code = decoded['code'];
        if (id is String && _shell.download?.id == id) {
          _failCurrentDownload(_downloadErrorText(code is String ? code : ''));
        }
      default:
        break;
    }
  }

  void _startDownload(Uri uri, {String? suggestedName}) {
    if (!mounted) return;
    final strings = AppStrings.of(context);
    if (UrlPolicy.classify(uri) != UrlAction.download) {
      _showMessage(strings.linkBlocked);
      return;
    }
    if (_shell.download != null) {
      _showMessage(strings.downloadAlreadyRunning);
      return;
    }
    final sourceName = (suggestedName ?? '').trim();
    final fallback = DownloadAssembler.sanitizeFileName(
      sourceName.isEmpty ? 'material' : sourceName,
    );
    final id =
        'dl-${DateTime.now().microsecondsSinceEpoch}-${++_downloadCounter}';
    _suggestedDownloadName = fallback;
    _currentMimeType = 'application/octet-stream';
    _shell.startDownload(id: id, name: fallback);
    _downloadTimer?.cancel();
    _downloadTimer = Timer(_downloadTimeoutDuration, () {
      if (!mounted) return;
      if (_shell.download?.id == id) {
        _failCurrentDownload(AppStrings.of(context).downloadTimeout);
      }
    });
    unawaited(_dispatchDownload(id, uri));
  }

  Future<void> _dispatchDownload(String id, Uri uri) async {
    try {
      await _webViewController.runJavaScript(
        '(function(){try{if(window.FortunaLmsDownload){'
        'window.FortunaLmsDownload.start(${jsonEncode(id)}, ${jsonEncode(uri.toString())});'
        '}}catch(e){}})();',
      );
    } catch (_) {
      if (mounted && _shell.download?.id == id) {
        _failCurrentDownload(AppStrings.of(context).downloadGenericError);
      }
    }
  }

  void _onDownloadStart(Map<String, dynamic> data) {
    final id = data['id'];
    if (id is! String || _shell.download?.id != id) return;
    final rawName = data['name'];
    final rawMime = data['mime'];
    final rawSize = data['size'];
    final actualName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : _suggestedDownloadName;
    final safeName = DownloadAssembler.sanitizeFileName(actualName);
    final mime = rawMime is String && rawMime.trim().isNotEmpty
        ? rawMime.trim()
        : 'application/octet-stream';
    final size = rawSize is num && rawSize >= 0 ? rawSize.toInt() : 0;
    try {
      _assembler.start(id: id, sizeBytes: size);
    } on DownloadProtocolException catch (error) {
      _failCurrentDownload(_downloadErrorText(error.code));
      return;
    }
    _currentMimeType = mime;
    _shell.updateDownloadMeta(id: id, name: safeName, totalBytes: size);
  }

  void _onDownloadChunk(Map<String, dynamic> data) {
    final id = data['id'];
    final seq = data['seq'];
    final chunk = data['data'];
    if (id is! String || seq is! num || chunk is! String) return;
    if (_shell.download?.id != id) return;
    try {
      final received = _assembler.addChunk(
        id: id,
        seq: seq.toInt(),
        data: chunk,
      );
      _shell.updateDownloadProgress(id: id, receivedBytes: received);
    } on DownloadProtocolException catch (error) {
      _failCurrentDownload(_downloadErrorText(error.code));
    }
  }

  Future<void> _finishDownload(String id) async {
    final current = _shell.download;
    if (current == null || current.id != id) return;
    final Uint8List bytes;
    try {
      bytes = _assembler.finish(id);
    } on DownloadProtocolException catch (error) {
      if (mounted) _failCurrentDownload(_downloadErrorText(error.code));
      return;
    }
    final name = current.name;
    final mime = _currentMimeType;
    try {
      final saved = await _downloadStore.save(bytes: bytes, fileName: name);
      if (!mounted || _shell.download?.id != id) return;
      _downloadTimer?.cancel();
      _downloadTimer = null;
      _shell.clearDownload(id);
      final strings = AppStrings.of(context);
      _showMessage(
        strings.fileSaved(p.basename(saved.path)),
        action: SnackBarAction(
          label: strings.open,
          onPressed: () => unawaited(_openFile(saved, mime)),
        ),
      );
    } catch (_) {
      if (mounted) {
        _failCurrentDownload(AppStrings.of(context).downloadGenericError);
      }
    }
  }

  void _failCurrentDownload(String message) {
    final current = _shell.download;
    if (current == null) return;
    _downloadTimer?.cancel();
    _downloadTimer = null;
    _assembler.abort(current.id);
    _shell.clearDownload(current.id);
    if (!mounted) return;
    _showMessage(message);
  }

  Future<void> _openFile(File file, String mime) async {
    try {
      final result = await OpenFilex.open(
        file.path,
        type: mime.split(';').first.trim(),
      );
      if (result.type != ResultType.done && mounted) {
        _showMessage(AppStrings.of(context).openFileError);
      }
    } catch (_) {
      if (mounted) _showMessage(AppStrings.of(context).openFileError);
    }
  }

  String _downloadErrorText(String code) {
    final strings = AppStrings.of(context);
    switch (code) {
      case 'AUTH':
        return strings.downloadAuthError;
      case 'DENIED':
      case 'HTTP':
        return strings.downloadAccessError;
      case 'TOO_LARGE':
        return strings.downloadTooLarge;
      case 'NETWORK':
      case 'READ':
      case 'TIMEOUT':
        return strings.downloadNetworkError;
      default:
        return strings.downloadGenericError;
    }
  }

  void _showMessage(String text, {SnackBarAction? action}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        duration: Duration(seconds: action == null ? 4 : 8),
      ),
    );
  }

  Future<void> _handleBack() async {
    var canGoBack = false;
    try {
      canGoBack = await _webViewController.canGoBack();
    } catch (_) {
      canGoBack = false;
    }
    if (canGoBack) {
      try {
        await _webViewController.goBack();
      } catch (_) {
        // Если история недоступна, системная кнопка «Назад» завершит экран.
      }
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_handleBack());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarContrastEnforced: false,
        ),
        child: Scaffold(
          backgroundColor: BrandColors.surface,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: _shell,
              builder: (context, _) {
                final failure = _shell.failure;
                final download = _shell.download;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    WebViewWidget(controller: _webViewController),
                    if (!_hasLoadedOnce && failure == null)
                      const Positioned.fill(child: BrandSplashView()),
                    if (failure != null)
                      Positioned.fill(
                        child: LmsErrorView(
                          kind: failure,
                          onRetry: () => unawaited(_retry()),
                        ),
                      ),
                    if (_hasLoadedOnce && failure == null && _shell.isLoading)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          value: _shell.progress > 0 ? _shell.progress : null,
                          minHeight: 3,
                          backgroundColor: Colors.transparent,
                          color: BrandColors.violet,
                        ),
                      ),
                    if (download != null)
                      Positioned(
                        top: 10,
                        left: 12,
                        right: 12,
                        child: DownloadBanner(download: download),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
