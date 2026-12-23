import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

/// Interactive barcode/QR scanner simulation sheet for search/header scanner button.
Future<String?> showQuickScannerSheet(
  BuildContext context, {
  required String title,
  required List<({String code, String label})> quickCodes,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      final motion = AppMotion.enabled(sheetContext);

      Widget scanLine = Container(
        height: 2,
        decoration: BoxDecoration(
          color: AppColors.accentOrange,
          boxShadow: [
            BoxShadow(
              color: AppColors.accentOrange.withValues(alpha: 0.7),
              blurRadius: 10,
            ),
          ],
        ),
      );
      if (motion) {
        scanLine = scanLine
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .moveY(begin: -38, end: 38, duration: 1100.ms);
      }

      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(title, style: AppTypography.sectionTitle),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const AppLucideIcon(LucideGlyph.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 130,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppColors.appBarGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const AppLucideIcon(
                      LucideGlyph.scanLine,
                      size: 56,
                      color: Colors.white24,
                    ),
                    Positioned(
                      left: 28,
                      right: 28,
                      child: scanLine,
                    ),
                    Positioned(
                      bottom: 12,
                      child: Text(
                        'Tap a sample tag below to simulate scan',
                        style: AppTypography.meta.copyWith(
                          color: AppColors.lightTextOnDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Recent bay & order tags', style: AppTypography.meta),
              const SizedBox(height: 8),
              ...quickCodes.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(sheetContext).pop(entry.code),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const AppLucideIcon(
                            LucideGlyph.qrCode,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${entry.code} · ${entry.label}',
                              style: AppTypography.body,
                            ),
                          ),
                          const AppLucideIcon(
                            LucideGlyph.chevronRight,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SecondaryActionButton(
                label: 'Close Scanner',
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
