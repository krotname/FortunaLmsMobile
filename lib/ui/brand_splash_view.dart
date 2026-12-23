import 'package:flutter/material.dart';

import 'brand.dart';

/// Стартовый экран и экран ожидания первой загрузки WebView.
/// Показывает фирменный знак, пока LMS отвечает; не имитирует готовность.
class BrandSplashView extends StatelessWidget {
  const BrandSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final medium =
        MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling;
    return ColoredBox(
      color: BrandColors.yellow,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/branding/splash_mark.png',
                width: 132,
                height: 132,
                semanticLabel: 'Знак АНО «ФОРТУНА»',
                errorBuilder: (_, _, _) => const Icon(
                  Icons.school_rounded,
                  size: 112,
                  color: BrandColors.ink,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Фортуна LMS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: BrandColors.ink,
                ),
                textScaler: medium,
              ),
              const SizedBox(height: 10),
              Text(
                'Учебная платформа АНО «ФОРТУНА»',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: BrandColors.ink.withValues(alpha: 0.72),
                ),
                textScaler: medium,
              ),
              const SizedBox(height: 30),
              Semantics(
                label: 'Загрузка',
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: BrandColors.ink.withValues(alpha: 0.78),
                    backgroundColor: BrandColors.ink.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
