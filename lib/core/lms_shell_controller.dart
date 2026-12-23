import 'package:flutter/foundation.dart';

import 'app_config.dart';

enum LmsLoadFailure { offline, server }

@immutable
class DownloadUi {
  const DownloadUi({
    required this.id,
    required this.name,
    this.receivedBytes = 0,
    this.totalBytes = 0,
  });

  final String id;
  final String name;
  final int receivedBytes;
  final int totalBytes;

  DownloadUi copyWith({String? name, int? receivedBytes, int? totalBytes}) {
    return DownloadUi(
      id: id,
      name: name ?? this.name,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
    );
  }
}

/// Состояние оболочки: загрузка страниц, ошибки сети и активное скачивание.
class LmsShellController extends ChangeNotifier {
  bool _isLoading = true;
  double _progress = 0;
  LmsLoadFailure? _failure;
  String _lastUrl = AppConfig.lmsHomeUrl;
  DownloadUi? _download;

  bool get isLoading => _isLoading;
  double get progress => _progress;
  LmsLoadFailure? get failure => _failure;
  String get lastUrl => _lastUrl;
  DownloadUi? get download => _download;

  void beginNavigation(String url) {
    _lastUrl = UrlPolicyNormalizer.normalize(url);
    _isLoading = true;
    _progress = 0;
    _failure = null;
    notifyListeners();
  }

  void updateProgress(int percent) {
    if (_failure != null) return;
    final next = (percent.clamp(0, 100)) / 100.0;
    if (next == _progress) return;
    _progress = next;
    notifyListeners();
  }

  void finishNavigation() {
    if (_failure != null) return;
    _isLoading = false;
    _progress = 1;
    notifyListeners();
  }

  void failNavigation(LmsLoadFailure failure) {
    _failure = failure;
    _isLoading = false;
    notifyListeners();
  }

  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    notifyListeners();
  }

  void startDownload({required String id, required String name}) {
    _download = DownloadUi(id: id, name: name);
    notifyListeners();
  }

  void updateDownloadMeta({
    required String id,
    required String name,
    required int totalBytes,
  }) {
    final current = _download;
    if (current == null || current.id != id) return;
    _download = current.copyWith(name: name, totalBytes: totalBytes);
    notifyListeners();
  }

  void updateDownloadProgress({
    required String id,
    required int receivedBytes,
  }) {
    final current = _download;
    if (current == null || current.id != id) return;
    final capped = current.totalBytes > 0 && receivedBytes > current.totalBytes
        ? current.totalBytes
        : receivedBytes;
    if (capped == current.receivedBytes) return;
    _download = current.copyWith(receivedBytes: capped);
    notifyListeners();
  }

  void clearDownload([String? id]) {
    if (_download == null) return;
    if (id != null && _download!.id != id) return;
    _download = null;
    notifyListeners();
  }
}

/// Нормализует URL только для внутреннего состояния; никакие внешние адреса
/// сюда не передаются — навигация дополнительно проверяется [UrlPolicy].
class UrlPolicyNormalizer {
  UrlPolicyNormalizer._();

  static String normalize(String url) {
    final parsed = Uri.tryParse(url.trim());
    if (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty) {
      return AppConfig.lmsHomeUrl;
    }
    return parsed.toString();
  }
}
