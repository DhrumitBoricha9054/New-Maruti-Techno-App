import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

/// 50px high borderless floating pill search bar with Lucide search icon & optional scanner trigger.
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
          height: 50,
          padding: const EdgeInsets.only(left: 16, right: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D111827),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
              BoxShadow(
                color: Color(0x05111827),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              const AppLucideIcon(
                LucideGlyph.search,
                color: AppColors.textSecondary,
                size: 18,
                strokeWidth: 1.8,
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
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller.clear();
                    onClear();
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const UseAnimationIcon(
                      type: UseAnimType.searchToX,
                      size: 15,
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
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const AppLucideIcon(
                      LucideGlyph.scanLine,
                      size: 16,
                      color: AppColors.accentOrange,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
