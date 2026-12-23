import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/lms_shell_controller.dart';
import 'brand.dart';

/// Компактный индикатор загрузки файла поверх WebView.
class DownloadBanner extends StatelessWidget {
  const DownloadBanner({super.key, required this.download});

  final DownloadUi download;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final total = download.totalBytes;
    final fraction = total > 0
        ? (download.receivedBytes / total).clamp(0.0, 1.0).toDouble()
        : null;
    final percent = fraction == null ? null : (fraction * 100).round();

    return Semantics(
      container: true,
      liveRegion: true,
      label: strings.downloading,
      value: percent == null ? null : strings.progressPercent(percent),
      child: Material(
        elevation: 6,
        shadowColor: BrandColors.ink.withValues(alpha: 0.18),
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Icon(Icons.download_rounded, color: BrandColors.violet, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.downloading,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: BrandColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      download.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: BrandColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 4,
                        backgroundColor: BrandColors.violetSoft,
                        color: BrandColors.violet,
                      ),
                    ),
                  ],
                ),
              ),
              if (percent != null) ...[
                const SizedBox(width: 12),
                Text(
                  strings.progressPercent(percent),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BrandColors.violet,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
