import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';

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
            const SizedBox(width: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _expanded = !_expanded),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _hasActive || _expanded
                      ? AppColors.primaryTint
                      : AppColors.surface,
                  shape: BoxShape.circle,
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
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AppLucideIcon(
                      LucideGlyph.slidersHorizontal,
                      size: 19,
                      color: _hasActive || _expanded
                          ? AppColors.accentOrange
                          : AppColors.textPrimary,
                    ),
                    if (_hasActive)
                      Positioned(
                        top: 11,
                        right: 11,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.accentOrange,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryTint,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: WarehouseCard(
                    padding: const EdgeInsets.all(14),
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
                            const SizedBox(width: 10),
                            Expanded(
                              child: WarehouseDateField(
                                controller: _toCtrl,
                                hintText: 'To date',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        WarehouseSearchableDropdown<int?>(
                          value: validPartyId,
                          hintText: widget.partyFilterLabel,
                          sheetTitle: widget.partyFilterLabel,
                          searchHint: 'Search party name...',
                          icon: LucideGlyph.users,
                          options: widget.parties
                              .map(
                                (p) => SearchableDropdownOption<int?>(
                                  value: p.id,
                                  label: p.name,
                                ),
                              )
                              .toList(),
                          onChanged: (val) => setState(() => _partyId = val),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: SecondaryActionButton(
                                height: 42,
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
                            const SizedBox(width: 10),
                            Expanded(
                              child: PrimaryActionButton(
                                height: 42,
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
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
