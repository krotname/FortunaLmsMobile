import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/lms_shell_controller.dart';
import 'brand.dart';

/// Полноэкранное состояние ошибки с понятной причиной и повтором.
/// Работает в портрете и ландшафте, при крупном системном шрифте.
class LmsErrorView extends StatelessWidget {
  const LmsErrorView({super.key, required this.kind, required this.onRetry});

  final LmsLoadFailure kind;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final offline = kind == LmsLoadFailure.offline;
    final title = offline ? strings.offlineTitle : strings.serverErrorTitle;
    final body = offline ? strings.offlineBody : strings.serverErrorBody;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9F7FF), BrandColors.surface],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 56),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: BrandColors.violetSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            offline
                                ? Icons.wifi_off_rounded
                                : Icons.cloud_off_rounded,
                            size: 40,
                            color: BrandColors.violet,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: BrandColors.ink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.45,
                            color: BrandColors.muted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        FilledButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(strings.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
