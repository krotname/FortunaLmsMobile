import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ui/brand.dart';
import 'ui/lms_shell_screen.dart';

class FortunaLmsApp extends StatelessWidget {
  const FortunaLmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.violet,
          brightness: Brightness.light,
        ).copyWith(
          primary: BrandColors.violet,
          onPrimary: Colors.white,
          secondary: BrandColors.coral,
          onSecondary: Colors.white,
          surface: Colors.white,
          onSurface: BrandColors.ink,
          error: BrandColors.danger,
          outline: BrandColors.outline,
        );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Фортуна LMS',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: BrandColors.surface,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: BrandColors.violet,
            foregroundColor: Colors.white,
            minimumSize: const Size(180, 52),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BrandColors.ink,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            height: 1.35,
          ),
          actionTextColor: BrandColors.yellow,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: BrandColors.violet,
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru'), Locale('en')],
      home: const LmsShellScreen(),
    );
  }
}
