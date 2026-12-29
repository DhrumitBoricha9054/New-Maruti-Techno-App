import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

class SearchableDropdownOption<T> {
  const SearchableDropdownOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// Modern floating searchable dropdown trigger & animated picker matching the
/// clean rounded pill card style, adapted to our rich burnt-tangerine palette.
class WarehouseSearchableDropdown<T> extends StatelessWidget {
  const WarehouseSearchableDropdown({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.hintText,
    this.sheetTitle,
    this.icon = LucideGlyph.users,
    this.searchHint = 'Search...',
    this.allowClear = true,
    this.enabled = true,
    this.compact = false,
  });

  final T? value;
  final List<SearchableDropdownOption<T>> options;
  final ValueChanged<T?> onChanged;
  final String hintText;
  final String? sheetTitle;
  final LucideGlyph icon;
  final String searchHint;
  final bool allowClear;
  final bool enabled;
  final bool compact;

  Future<void> _openPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final allowMotion = AppMotion.enabled(context);

    final picked = await showGeneralDialog<_PickerResult<T>>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss picker',
      barrierColor: Colors.black.withValues(alpha: 0.24),
      transitionDuration:
          allowMotion ? const Duration(milliseconds: 240) : Duration.zero,
      transitionBuilder: (dialogCtx, animation, _, child) {
        if (!allowMotion) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 6 * animation.value,
            sigmaY: 6 * animation.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
      pageBuilder: (dialogContext, _, _) {
        return _SearchableDropdownModal<T>(
          title: sheetTitle ?? hintText,
          searchHint: searchHint,
          icon: icon,
          selectedValue: value,
          options: options,
          allowClear: allowClear,
          clearLabel: hintText,
        );
      },
    );

    if (picked != null) {
      onChanged(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    SearchableDropdownOption<T>? selected;
    for (final opt in options) {
      if (opt.value == value) {
        selected = opt;
        break;
      }
    }
    final hasValue = selected != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => _openPicker(context) : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          height: compact ? 44 : 48,
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
          decoration: BoxDecoration(
            color: hasValue ? AppColors.primaryTint : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: hasValue
                  ? AppColors.accentOrange.withValues(alpha: 0.45)
                  : const Color(0xFFEAECEF),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              if (!compact) ...[
                AppLucideIcon(
                  icon,
                  size: 16,
                  color: hasValue
                      ? AppColors.accentOrange
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  selected?.label ?? hintText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.searchInput.copyWith(
                    fontSize: compact ? 12 : 12.8,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    color: hasValue
                        ? AppColors.textPrimary
                        : AppColors.textTertiary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Transform.rotate(
                angle: 1.5708,
                child: AppLucideIcon(
                  LucideGlyph.chevronRight,
                  size: compact ? 13 : 15,
                  color: hasValue
                      ? AppColors.accentOrange
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerResult<T> {
  const _PickerResult(this.value);
  final T? value;
}

class _SearchableDropdownModal<T> extends StatefulWidget {
  const _SearchableDropdownModal({
    required this.title,
    required this.searchHint,
    required this.icon,
    required this.selectedValue,
    required this.options,
    required this.allowClear,
    required this.clearLabel,
  });

  final String title;
  final String searchHint;
  final LucideGlyph icon;
  final T? selectedValue;
  final List<SearchableDropdownOption<T>> options;
  final bool allowClear;
  final String clearLabel;

  @override
  State<_SearchableDropdownModal<T>> createState() =>
      _SearchableDropdownModalState<T>();
}

class _SearchableDropdownModalState<T>
    extends State<_SearchableDropdownModal<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options.where((o) {
            final hay =
                '${o.label} ${o.subtitle ?? ''}'.toLowerCase();
            return hay.contains(q);
          }).toList();

    final mq = MediaQuery.of(context);
    final maxH = (mq.size.height - mq.viewInsets.bottom) * 0.72;

    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          mq.viewInsets.bottom + 24,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: maxH.clamp(240.0, 560.0),
            ),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22111827),
                  blurRadius: 40,
                  offset: Offset(0, 16),
                ),
                BoxShadow(
                  color: Color(0x0A111827),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: AppTypography.sectionTitle.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.25,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: IconButton(
                        tooltip: 'Close',
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const AppLucideIcon(
                            LucideGlyph.x,
                            size: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Search pill input with crisp burnt-tangerine ring matching reference.
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.accentOrange.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentOrange.withValues(alpha: 0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: AppTypography.searchInput.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: widget.searchHint,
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
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: AppLucideIcon(
                              LucideGlyph.x,
                              size: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      const AppLucideIcon(
                        LucideGlyph.search,
                        size: 18,
                        color: AppColors.accentOrange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'No matching results',
                              style: AppTypography.meta.copyWith(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : ListView(
                          shrinkWrap: true,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.zero,
                          children: [
                            if (widget.allowClear && _query.isEmpty) ...[
                              _OptionPillRow(
                                icon: widget.icon,
                                label: widget.clearLabel,
                                selected: widget.selectedValue == null,
                                onTap: () => Navigator.of(context)
                                    .pop(_PickerResult<T>(null)),
                              ),
                              const SizedBox(height: 8),
                            ],
                            for (var i = 0; i < filtered.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              _OptionPillRow(
                                icon: widget.icon,
                                label: filtered[i].label,
                                subtitle: filtered[i].subtitle,
                                selected:
                                    filtered[i].value == widget.selectedValue,
                                onTap: () => Navigator.of(context)
                                    .pop(_PickerResult<T>(filtered[i].value)),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionPillRow extends StatelessWidget {
  const _OptionPillRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final LucideGlyph icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTint : const Color(0xFFF8F9FB),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.accentOrange.withValues(alpha: 0.45)
                : const Color(0xFFECEEF2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            AppLucideIcon(
              icon,
              size: 17,
              color: selected
                  ? AppColors.accentOrange
                  : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (selected)
              const AppLucideIcon(
                LucideGlyph.check,
                size: 16,
                strokeWidth: 2.2,
                color: AppColors.accentOrange,
              ),
          ],
        ),
      ),
    );
  }
}
