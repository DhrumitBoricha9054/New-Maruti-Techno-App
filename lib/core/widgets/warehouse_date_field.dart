import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

/// Read-only `YYYY-MM-DD` date selector field that opens a themed [showDatePicker].
class WarehouseDateField extends StatelessWidget {
  const WarehouseDateField({
    super.key,
    required this.controller,
    this.hintText = 'YYYY-MM-DD',
    this.enabled = true,
    this.fillColor = AppColors.background,
  });

  final TextEditingController controller;
  final String hintText;
  final bool enabled;
  final Color fillColor;

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final parsed = DateTime.tryParse(controller.text.trim());
    final initialDate = parsed ?? now;

    final firstDate = DateTime(2020);
    final lastDate = DateTime(2035, 12, 31);
    final clampedInitial = initialDate.isBefore(firstDate)
        ? firstDate
        : (initialDate.isAfter(lastDate) ? lastDate : initialDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (dialogContext, child) {
        final base = Theme.of(dialogContext);
        return Theme(
          data: base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      controller.text = formatIsoDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final rawText = value.text.trim();
        final hasValue = rawText.isNotEmpty;
        final displayText = hasValue ? rawText : hintText;

        return Material(
          color: fillColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _pickDate(context) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.searchInput.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: hasValue
                            ? AppColors.textPrimary
                            : AppColors.textTertiary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AppLucideIcon(
                    LucideGlyph.calendar,
                    size: 16,
                    color: enabled ? AppColors.primary : AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
