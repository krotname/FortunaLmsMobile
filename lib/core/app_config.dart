/// Неизменяемая конфигурация клиента «Фортуна LMS».
///
/// Приложение является мобильным клиентом действующей LMS АНО «ФОРТУНА»
/// и не содержит секретов или тестовых обходов.
class AppConfig {
  AppConfig._();

  static const String appNameRu = 'Фортуна LMS';
  static const String appNameEn = 'Fortuna LMS';

  static const String lmsOrigin = 'https://lms.school-fortuna.ru';
  static const String lmsHomeUrl = '$lmsOrigin/';

  static const String marketingOrigin = 'https://school-fortuna.ru';
  static const String supportEmail = 'info@school-fortuna.ru';
  static const String privacyPolicyUrl =
      'https://school-fortuna.ru/politika-konfidencialnosti/';

  static const String versionName = '1.0.0';
  static const int buildNumber = 1;
}
