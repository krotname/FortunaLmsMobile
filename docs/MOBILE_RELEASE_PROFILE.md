# Профиль выпуска «Фортуна LMS» (Android/iOS)

Актуализировано по состоянию на 24.12.2026, 02:50 МСК.

## Идентификаторы

| Параметр | Android | iOS |
|---|---|---|
| Название | Фортуна LMS | Фортуна LMS |
| Package / Bundle ID | `ru.schoolfortuna.fortunalms` | `ru.schoolfortuna.fortunalms` |
| Версия | versionName `1.0.0`, release versionCode `6` (workflow) | `1.0.0` (build `1`) |
| Min SDK | Android 7.0 (API 24) | iOS 15.0 |
| Pubspec | `1.0.0+1` (переопределяется workflow) | — |

Google Play: приложение `4975729702761624945`, аккаунт разработчика
**ANO FORTUNA** `9025286453130744755` (владелец `nightsignalatlas@gmail.com`).
Публичная страница приложения:
https://play.google.com/store/apps/details?id=ru.schoolfortuna.fortunalms

## Подпись Android

- Постоянный ключ проекта: alias `fortuna-lms-upload`, RSA 4096,
  SHA384withRSA, PKCS12, срок до 2056 г.
- SHA-256 сертификата (канонический эталон, hex без двоеточий):
  `232DF305E64CE255B7B552C71A5608C5D6B19A61DA1D17514BCDAC3F196A076E`
  (с двоеточиями: `23:2D:F3:05:E6:4C:E2:55:B7:B5:52:C7:1A:56:08:C5:D6:B1:9A:61:DA:1D:17:51:4B:CD:AC:3F:19:6A:07:6E`).
- SHA-256 keystore: `b281688742f74eed7e72ad688c026c5ff2ec683c3155c04f3da76896eeafdc4d`
  (восстанавливается из Vaultwarden item `9d5444e5-2192-4452-8db7-8cbd965b180b`).
- GitHub Secrets репозитория: `ANDROID_KEYSTORE_BASE64`,
  `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
  Variable: `ANDROID_RELEASE_CERT_SHA256`.
- **Google Play App Signing:** 24.12.2026 ключ приложения заменён на собственный
  через PEPK (страница «Подписи приложений» → «Предоставить копию ключа»),
  загружен `fortuna-pepk-upload.zip`, Digital Asset Links показывает
  отпечаток `23:2D:F3:...:07:6E`. Ранее созданный Google-ключ
  (`8A:A8:84:...:20:CC`) выведен из использования; загруженные до замены
  бандлы (versionCode 3 и 5) удалены вместе с черновиком, требуется новая
  сборка versionCode 6.
- Ключ загрузки AAB совпадает с каноническим сертификатом (тот же alias);
  workflow проверяет SHA-256 AAB/APK через keytool/apksigner.

## Материалы Google Play

- Категория: **Образование**; контакт: `info@school-fortuna.ru`, сайт
  `school-fortuna.ru`, телефон не указан.
- Store listing ru-RU: название, краткое и полное описание, иконка 512×512,
  feature graphic 1024×500, 5 скриншотов смартфона 1080×1920
  (`assets/store/screenshots/01-login.png` … `05-assignment.png`).
- Политика конфиденциальности: https://school-fortuna.ru/personal-data/
- Удаление аккаунта/данных:
  https://krotname.github.io/FortunaLmsMobile/account-deletion.html
  (исходник — `docs/account-deletion.html`).
- App content: все декларации заполнены (0 требуемых действий):
  реклама — нет; доступ к приложению — учётные данные демо-ученика;
  возрастные ограничения — IARC (ClassInd L, ESRB E, PEGI 3+, USK 0,
  IARC 3+, Google Play 3+); целевая аудитория 18+; Data safety — собираются
  имя и email для входа/аккаунта, не передаются третьим сторонам, шифруются
  при передаче; рекламный идентификатор — нет; госучреждение — нет;
  финансовые функции — нет; здоровье — нет.
- Страны распространения: **Россия** (1 страна/регион в production).

## Статус выпуска

- **Отправлено на проверку Google Play.** Production: «Активно. Выпуск
  1.0.0 (6) проходит проверку», 1 страна/регион (Россия), в треке —
  «На рассмотрении»; в обзоре публикации — «Изменения на проверке».
  Публикация ещё **не произошла**; нужно дождаться результата проверки Google.
- Сборка: versionCode 6 (run 51462857157), AAB проверен workflow, подпись
  загрузки — канонический сертификат 232DF3…A076E; приложение подписано
  в Google Play тем же сертификатом, заменённым через PEPK. Версия 6:
  манифест без READ_MEDIA_* и READ_EXTERNAL_STORAGE.
- History: versionCode 1 (run 51438270538, APK/ AAB подписаны), versionCode 2
  (51441601025, исправление мобильной вёрстки), versionCode 3 (51445023861,
  cookie-мост), versionCode 4 (51454151682, диагностика), versionCode 5
  (51456305671, манифест без media-разрешений), versionCode 6 (готовится,
  run 51462857157) — новая подпись Google Play.
- Неудачи: run 51452758896 — падение analyze из-за `avoid_print` (исправлено
  на `debugPrint` в run 51454151682).

## iOS

- Исходники: `ios/Runner`, Bundle ID `ru.schoolfortuna.fortunalms`, иконки,
  LaunchScreen, локализации ru/en, `ITSAppUsesNonExemptEncryption=false`.
- В `AppDelegate.swift` добавлен MethodChannel cookie-сессии (эксперим.).
- **Unsigned release-сборка успешно выполнена** на Mac (Xcode 27.2, Flutter
  3.47.4): `flutter build ios --release --no-codesign` →
  `build/ios/iphoneos/Runner.app` (16,9 МБ). По пути исправлена сигнатура
  замыкания WKHTTPCookieStore.setCookie (Xcode 27 / iOS SDK).
- Подпись и публикация в App Store **не выполнялись**:
  у АНО «ФОРТУНА» нет команды Apple Developer; доступна только личная
  индивидуальная команда владельца `QN6K4HGMG4` (Andrei Ovcharenko).
  Публикация от личного имени без решения владельца недопустима. Нужен выбор:
  оформить организационную команду Apple (DUNS `775555974`, $99/год) или
  явно разрешить публикацию под личной командой.

## Проверки на Pixel 6 Pro

- Устройство `21071FDEE004FT`, Android 17 (API 36), 1440×3120.
- Проверено на подписанных сборках (включая финальную versionCode 6):
  установка/обновление APK, вход в LMS, кабинет с карточками курсов, курс,
  урок (текст, материалы, задания), скачивание SVG и открытие через chooser
  после удаления media-разрешений. Обработка ошибок сети реализована и
  покрыта unit-тестами; отдельный E2E-сценарий offline/retry, поворот и
  split-screen на устройстве в этой сессии не перепроверялись.
- Баги, исправленные по итогам: обрезанная Vaadin Grid на дашборде/курсе →
  карточки; нечитаемые ссылки на экране входа → белые подложки; лишние
  media-разрешения `open_filex` → удалены из манифеста.
- Остающееся ограничение: после холодного старта требуется повторный вход
  (см. docs/ARCHITECTURE.md).
