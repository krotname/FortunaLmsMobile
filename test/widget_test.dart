import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fortuna_lms/core/lms_shell_controller.dart';
import 'package:fortuna_lms/ui/brand.dart';
import 'package:fortuna_lms/ui/brand_splash_view.dart';
import 'package:fortuna_lms/ui/download_banner.dart';
import 'package:fortuna_lms/ui/error_view.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('ru'),
  double textScale = 1.0,
  Size size = const Size(390, 844),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: BrandColors.violet,
          brightness: Brightness.light,
        ),
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets('offline error view shows Russian copy and retries', (
    tester,
  ) async {
    var retries = 0;
    await _pump(
      tester,
      LmsErrorView(kind: LmsLoadFailure.offline, onRetry: () => retries++),
    );

    expect(find.text('Нет подключения'), findsOneWidget);
    expect(
      find.text('Проверьте подключение к интернету и попробуйте снова.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Повторить'));
    await tester.pump();
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('error view is localized to English', (tester) async {
    await _pump(
      tester,
      LmsErrorView(kind: LmsLoadFailure.server, onRetry: () {}),
      locale: const Locale('en'),
    );

    expect(find.text('Could not open LMS'), findsOneWidget);
    expect(
      find.text('The server is temporarily unavailable. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('error view survives narrow landscape and large text', (
    tester,
  ) async {
    await _pump(
      tester,
      LmsErrorView(kind: LmsLoadFailure.offline, onRetry: () {}),
      size: const Size(320, 300),
      textScale: 2.0,
    );
    expect(find.text('Повторить'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('download banner shows file name, percentage and progress', (
    tester,
  ) async {
    await _pump(
      tester,
      const Padding(
        padding: EdgeInsets.all(12),
        child: Align(
          alignment: Alignment.topCenter,
          child: DownloadBanner(
            download: DownloadUi(
              id: 'dl-1',
              name: 'Программа «Основы Java».pdf',
              receivedBytes: 500,
              totalBytes: 1000,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Загрузка файла…'), findsOneWidget);
    expect(find.text('Программа «Основы Java».pdf'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    final indicator = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(indicator.value, 0.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('download banner supports unknown size', (tester) async {
    await _pump(
      tester,
      const DownloadBanner(
        download: DownloadUi(id: 'dl-2', name: 'file.bin'),
      ),
    );
    expect(find.text('file.bin'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    final indicator = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(indicator.value, isNull);
  });

  testWidgets('brand splash renders the official name', (tester) async {
    await _pump(tester, const BrandSplashView());
    expect(find.text('Фортуна LMS'), findsOneWidget);
    expect(find.text('Учебная платформа АНО «ФОРТУНА»'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
