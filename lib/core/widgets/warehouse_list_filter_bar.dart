import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';

/// Shared search + expandable Date Range / Party filter header for list screens.
class WarehouseDatePartyFilterBar extends StatefulWidget {
  const WarehouseDatePartyFilterBar({
    super.key,
    required this.searchController,
    required this.searchHint,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.fromDate,
    required this.toDate,
    required this.selectedPartyId,
    required this.partyFilterLabel,
    required this.parties,
    required this.onApplyFilters,
  });

  final TextEditingController searchController;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final String fromDate;
  final String toDate;
  final int? selectedPartyId;
  final String partyFilterLabel;
  final List<({int id, String name})> parties;
  final void Function(String from, String to, int? partyId) onApplyFilters;

  @override
  State<WarehouseDatePartyFilterBar> createState() =>
      _WarehouseDatePartyFilterBarState();
}

class _WarehouseDatePartyFilterBarState
    extends State<WarehouseDatePartyFilterBar> {
  bool _expanded = false;
  late final TextEditingController _fromCtrl;
  late final TextEditingController _toCtrl;
  int? _partyId;

  @override
  void initState() {
    super.initState();
    _fromCtrl = TextEditingController(text: widget.fromDate);
    _toCtrl = TextEditingController(text: widget.toDate);
    _partyId = widget.selectedPartyId;
  }

  @override
  void didUpdateWidget(covariant WarehouseDatePartyFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fromDate != widget.fromDate &&
        _fromCtrl.text != widget.fromDate) {
      _fromCtrl.text = widget.fromDate;
    }
    if (oldWidget.toDate != widget.toDate && _toCtrl.text != widget.toDate) {
      _toCtrl.text = widget.toDate;
    }
    if (oldWidget.selectedPartyId != widget.selectedPartyId) {
      _partyId = widget.selectedPartyId;
    }
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  bool get _hasActive =>
      widget.fromDate.isNotEmpty ||
      widget.toDate.isNotEmpty ||
      widget.selectedPartyId != null;

  @override
  Widget build(BuildContext context) {
    final validPartyId =
        widget.parties.any((p) => p.id == _partyId) ? _partyId : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: WarehouseSearchBar(
                controller: widget.searchController,
                hintText: widget.searchHint,
                onChanged: widget.onSearchChanged,
                onClear: widget.onSearchClear,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _hasActive || _expanded
                      ? AppColors.primaryTint
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _hasActive || _expanded
                        ? AppColors.primary.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AppLucideIcon(
                      LucideGlyph.slidersHorizontal,
                      size: 19,
                      color: _hasActive || _expanded
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    if (_hasActive)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accentOrange,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_expanded) ...[
          const SizedBox(height: 10),
          WarehouseCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: WarehouseDateField(
                        controller: _fromCtrl,
                        hintText: 'From date',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: WarehouseDateField(
                        controller: _toCtrl,
                        hintText: 'To date',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  initialValue: validPartyId,
                  isExpanded: true,
                  style: AppTypography.searchInput.copyWith(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    hintText: widget.partyFilterLabel,
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(
                        widget.partyFilterLabel,
                        style: AppTypography.meta,
                      ),
                    ),
                    ...widget.parties.map(
                      (p) => DropdownMenuItem<int?>(
                        value: p.id,
                        child: Text(
                          p.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _partyId = val),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryActionButton(
                        height: 40,
                        label: 'Reset',
                        onPressed: () {
                          _fromCtrl.clear();
                          _toCtrl.clear();
                          setState(() {
                            _partyId = null;
                            _expanded = false;
                          });
                          widget.onApplyFilters('', '', null);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PrimaryActionButton(
                        height: 40,
                        label: 'Apply Filters',
                        onPressed: () {
                          setState(() => _expanded = false);
                          widget.onApplyFilters(
                            _fromCtrl.text.trim(),
                            _toCtrl.text.trim(),
                            _partyId,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
