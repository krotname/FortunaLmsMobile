import 'app_config.dart';

/// Что делать с URL, по которому переходит WebView.
enum UrlAction { internal, download, external, blocked }

/// Единая политика навигации: LMS открывается внутри приложения,
/// скачивание материалов перехватывается, остальные HTTPS-ссылки
/// открываются во внешнем браузере. Небезопасные схемы запрещены.
class UrlPolicy {
  UrlPolicy._();

  static final RegExp _materialDownloadPath = RegExp(
    r'^/materials/\d+/download/?$',
  );

  static bool isMaterialDownloadPath(String path) =>
      _materialDownloadPath.hasMatch(path);

  static UrlAction classify(Uri uri) {
    if (uri.userInfo.isNotEmpty) {
      return UrlAction.blocked;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'mailto' || scheme == 'tel') {
      return UrlAction.external;
    }
    if (scheme != 'https') {
      return UrlAction.blocked;
    }
    if (uri.hasPort && uri.port != 443) {
      return UrlAction.blocked;
    }
    final host = uri.host.toLowerCase();
    if (host == 'lms.school-fortuna.ru') {
      return isMaterialDownloadPath(uri.path)
          ? UrlAction.download
          : UrlAction.internal;
    }
    // Маркетинговый сайт, политика конфиденциальности и прочие HTTPS-ссылки
    // открываем в системном браузере, чтобы не выпускать пользователя
    // из доверенного контура приложения.
    return UrlAction.external;
  }

  static Uri? tryParseHttps(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  static bool isTrustedLmsUrl(String? raw) {
    final uri = tryParseHttps(raw);
    return uri != null &&
        uri.host.toLowerCase() == Uri.parse(AppConfig.lmsOrigin).host &&
        uri.userInfo.isEmpty &&
        (!uri.hasPort || uri.port == 443);
  }
}
