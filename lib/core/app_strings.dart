import 'package:flutter/widgets.dart';

/// Строки нативного интерфейса. Содержимое самой LMS приходит с сервера
/// на русском языке; оболочка локализуется на русский и английский.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ru';
    return AppStrings(code == 'en' ? 'en' : 'ru');
  }

  bool get isEnglish => languageCode == 'en';

  String get appTitle => isEnglish ? 'Fortuna LMS' : 'Фортуна LMS';
  String get loading => isEnglish ? 'Loading…' : 'Загрузка…';
  String get retry => isEnglish ? 'Try again' : 'Повторить';
  String get open => isEnglish ? 'Open' : 'Открыть';

  String get offlineTitle => isEnglish ? 'No connection' : 'Нет подключения';
  String get offlineBody => isEnglish
      ? 'Check your internet connection and try again.'
      : 'Проверьте подключение к интернету и попробуйте снова.';

  String get serverErrorTitle =>
      isEnglish ? 'Could not open LMS' : 'Не удалось открыть LMS';
  String get serverErrorBody => isEnglish
      ? 'The server is temporarily unavailable. Please try again.'
      : 'Сервер временно недоступен. Попробуйте ещё раз.';

  String get linkBlocked => isEnglish
      ? 'The link was blocked by the security policy.'
      : 'Ссылка заблокирована политикой безопасности.';
  String get linkOpenError => isEnglish
      ? 'Could not open the link in the browser.'
      : 'Не удалось открыть ссылку в браузере.';

  String get downloading => isEnglish ? 'Downloading file…' : 'Загрузка файла…';
  String get downloadAlreadyRunning => isEnglish
      ? 'Another file is still downloading.'
      : 'Дождитесь окончания загрузки другого файла.';

  String get downloadErrorTitle =>
      isEnglish ? 'Could not download the file' : 'Не удалось скачать файл';
  String get downloadAuthError => isEnglish
      ? 'Your session has expired. Sign in again and retry the download.'
      : 'Сессия истекла. Войдите снова и повторите загрузку.';
  String get downloadAccessError => isEnglish
      ? 'Access to the file is closed. Check the course access period.'
      : 'Доступ к файлу закрыт. Проверьте срок доступа к курсу.';
  String get downloadTooLarge => isEnglish
      ? 'The file is too large to download in the app.'
      : 'Файл слишком большой для загрузки в приложении.';
  String get downloadNetworkError => isEnglish
      ? 'Network error while downloading. Check your connection and try again.'
      : 'Сетевая ошибка при загрузке. Проверьте подключение и попробуйте ещё раз.';
  String get downloadTimeout => isEnglish
      ? 'The download took too long. Please try again.'
      : 'Загрузка заняла слишком много времени. Попробуйте ещё раз.';
  String get downloadGenericError => isEnglish
      ? 'The file could not be downloaded. Please try again.'
      : 'Не удалось скачать файл. Попробуйте ещё раз.';
  String get openFileError => isEnglish
      ? 'Could not open the file on this device.'
      : 'Не удалось открыть файл на этом устройстве.';

  String fileSaved(String name) =>
      isEnglish ? 'File saved: $name' : 'Файл сохранён: $name';

  String progressPercent(int percent) => '$percent%';
}
