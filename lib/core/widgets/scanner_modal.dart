import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';

/// Interactive barcode/QR scanner simulation sheet for the header scanner button.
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
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 130,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 56,
                    color: Colors.white24,
                  ),
                  Positioned(
                    left: 28,
                    right: 28,
                    child: Container(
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
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveY(begin: -38, end: 38, duration: 1100.ms),
                  ),
                  const Positioned(
                    bottom: 12,
                    child: Text(
                      'Tap a sample tag below to simulate scan',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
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
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(sheetContext).pop(entry.code),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_2_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${entry.code} · ${entry.label}',
                            style: AppTypography.body,
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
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
