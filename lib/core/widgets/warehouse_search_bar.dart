import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

/// 48px high pill search bar (radius 24, white) with Lucide search icon & optional scanner trigger.
class WarehouseSearchBar extends StatelessWidget {
  const WarehouseSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    this.onScanTap,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback? onScanTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return Container(
          height: AppSpacing.minTouchTarget,
          padding: const EdgeInsets.only(left: 18, right: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const AppLucideIcon(
                LucideGlyph.search,
                color: AppColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  style: AppTypography.searchInput,
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: AppTypography.searchInput.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              if (hasText)
                GestureDetector(
                  onTap: () {
                    controller.clear();
                    onClear();
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: UseAnimationIcon(
                      type: UseAnimType.searchToX,
                      size: 18,
                      color: AppColors.textSecondary,
                      progress: 1.0,
                    ),
                  ),
                )
              else if (onScanTap != null)
                IconButton(
                  onPressed: onScanTap,
                  tooltip: 'Scan barcode',
                  visualDensity: VisualDensity.compact,
                  icon: const AppLucideIcon(
                    LucideGlyph.scanLine,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
