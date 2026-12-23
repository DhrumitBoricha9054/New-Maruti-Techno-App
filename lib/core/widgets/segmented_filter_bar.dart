import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';

class FilterSegmentItem<T> {
  const FilterSegmentItem({
    required this.value,
    required this.label,
  });

  final T value;
  final String label;
}

/// White pill container (padding 4, radius 26) with 44px tabs; active tab #161B26 with white text.
class SegmentedFilterBar<T> extends StatelessWidget {
  const SegmentedFilterBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<FilterSegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.value == selected;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(item.value),
              child: AnimatedContainer(
                duration: motion ? const Duration(milliseconds: 220) : Duration.zero,
                curve: Curves.easeOutCubic,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.textPrimary : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.filterTab.copyWith(
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
