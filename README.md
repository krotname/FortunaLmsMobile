# Фортуна LMS — мобильное приложение

Официальный мобильный клиент учебной платформы АНО «ФОРТУНА»
([lms.school-fortuna.ru](https://lms.school-fortuna.ru/)) для Android и iOS.
Приложение открывает действующую LMS с полноценной авторизацией, курсами,
уроками, материалами и заданиями, добавляя нативную оболочку: стартовый экран,
обработку отсутствия сети и повторов, системную кнопку «Назад», открытие
внешних ссылок в браузере и скачивание материалов урока в приватный каталог
с открытием системным просмотрщиком.

Публикация Android-релиза выполняется в Google Play под аккаунтом разработчика
**ANO FORTUNA** (идентификатор 9025286453130744755). iOS-сборка готовится для
существующей команды Apple владельца; отдельной организационной команды Apple
у АНО «ФОРТУНА» на момент разработки нет.

## Что умеет версия 1.0.0

- Вход по email и паролю действующей LMS. Приложение пытается сохранить
  сессионную cookie LMS в приватном каталоге и восстановить её при следующем
  запуске; на проверенном Pixel 6 Pro после холодного старта сервер всё равно
  возвращает гостевую страницу, поэтому требуется повторный вход. Это
  известное ограничение версии 1.0.0: постоянная сессия требует доработки
  (см. docs/ARCHITECTURE.md).
- «Кабинет ученика»: назначенные курсы, сроки доступа, переход к урокам.
- Уроки: текст, материалы, задания, отправка ответов, отметка изученного,
  результаты — всё, что предоставляет веб-версия LMS.
- Скачивание материалов `/materials/{id}/download` через JS-мост: файл
  проверяется по размеру и сигнатуре base64, сохраняется в
  `Documents/downloads` приложения и открывается системным просмотрщиком.
- Внешние HTTPS-ссылки (маркетинговый сайт, политика конфиденциальности)
  открываются в системном браузере; `http:`, `javascript:`, `file:` и
  прочие небезопасные схемы блокируются.
- Нативные состояние загрузки, экран отсутствия сети и ошибки сервера с
  повтором; back-навигация по истории WebView; адаптация к повороту экрана,
  крупному системному шрифту и split-screen.
- Русский и английский языки нативной оболочки; контент LMS — на русском.

Подробности архитектуры и границ — в [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Стек и версии

- Flutter 3.47.4 (Dart 3.13.3), Material 3.
- Пакеты: `webview_flutter`, `url_launcher`, `path_provider`, `open_filex`,
  `flutter_localizations`.
- Android: `applicationId = ru.schoolfortuna.fortunalms`, versionName `1.0.0`;
  release-сборка задаёт versionCode параметром workflow (актуальная сборка —
  versionCode `6`).
- iOS: bundle ID `ru.schoolfortuna.fortunalms`, версия `1.0.0` (build `1`),
  минимум iOS 15.0.

## Локальная проверка

На рабочей станции ADLER-LENOVO локальные сборки и компиляция запрещены,
поэтому тесты и сборки выполняются в GitHub Actions (публичный репозиторий,
hosted `ubuntu-latest`) и на разрешённом Mac для iOS.

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

CI workflow `.github/workflows/ci.yml` запускает анализ, unit/widget-тесты и
проверочную release-сборку APK. Подписанные AAB и универсальный APK собирает
ручной workflow `.github/workflows/android-release.yml`.

## Подпись Android

- `android/key.properties` и keystore в Git не попадают (см. `.gitignore`).
- GitHub Secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- Repository variable `ANDROID_RELEASE_CERT_SHA256` содержит SHA-256
  сертификата (hex без двоеточий). Workflow сверяет с ним подпись AAB и APK.
- Постоянный сертификат обновления закрепляется в `docs/MOBILE_RELEASE_PROFILE.md`
  и в матрице приложений и сторов. Ключ загрузки Google Play App Signing
  должен совпадать с этим сертификатом (выбор собственного ключа при первом
  релизе).
- Ротация ключа, смена package/bundle ID и сторонние ключи не допускаются без
  отдельного решения владельца.

## Ссылки

- LMS: <https://lms.school-fortuna.ru/>
- Сайт организации: <https://school-fortuna.ru/>
- Политика конфиденциальности: <https://school-fortuna.ru/personal-data/>
- Поддержка: <info@school-fortuna.ru>
