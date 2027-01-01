import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';
import 'package:flutter_application_1/features/inventory/domain/usecases/manage_inventory.dart';
import 'package:flutter_application_1/features/inventory/presentation/bloc/inventory_bloc.dart';

/// Inventory page (`/api/inventory`): defaults to Supplier (PI) items,
/// removes the History icon button, and opens Stock History by tapping Item Name.
class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    this.onDataMutated,
    this.onOpenProfile,
  });

  final VoidCallback? onDataMutated;
  final VoidCallback? onOpenProfile;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final _searchCtrl = TextEditingController();
  String _stockStatusFilter = 'all';
  String _unitFilter = 'all';

  static int _compareDatesDesc(String a, String b) {
    final da = DateTime.tryParse(a.trim());
    final db = DateTime.tryParse(b.trim());
    if (da != null && db != null) return db.compareTo(da);
    if (db != null) return 1;
    if (da != null) return -1;
    return b.trim().compareTo(a.trim());
  }

  static String _formatDateOnly(String raw) {
    final d = formatDisplayDate(raw);
    if (d.isEmpty) return '';
    final dmyMatch = RegExp(r'^(\d{2}-\d{2}-\d{4})').firstMatch(d);
    return dmyMatch != null ? dmyMatch.group(1)! : d;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openStockHistory(InventoryStockItem item) async {
    final isAlloy = item.isSystem;
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    var activeTab = 0; // 0 = All History, 1 = Date Wise
    var future = sl<GetInventoryHistoryDetail>()(
      InventoryHistoryParams(itemId: item.id),
    );

    String fmtGrams(double kg) {
      final gm = kg * 1000.0;
      return '${gm == gm.roundToDouble() ? gm.toInt() : gm.toStringAsFixed(2)} gm';
    }

    String fmtDirectGrams(double gm) {
      return '${gm == gm.roundToDouble() ? gm.toInt() : gm.toStringAsFixed(gm < 1 ? 3 : 2)} gm';
    }

    await showWarehouseBottomSheet<void>(
      context: context,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return FutureBuilder(
              future: future,
              builder: (context, snapshot) {
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.82,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WarehouseSheetHeader(
                        title: '${item.name} · Stock History',
                        subtitle: isAlloy
                            ? 'Current Balance: ${item.formattedStockGrams}'
                            : 'Current Balance: ${item.formattedStock}',
                        onClose: () => Navigator.of(sheetContext).maybePop(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _HistoryTabButton(
                              label: 'All History',
                              selected: activeTab == 0,
                              onTap: () => setModalState(() => activeTab = 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HistoryTabButton(
                              label: 'Date Wise',
                              selected: activeTab == 1,
                              onTap: () => setModalState(() => activeTab = 1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (activeTab == 1) ...[
                        Row(
                          children: [
                            Expanded(
                              child: WarehouseDateField(
                                controller: fromCtrl,
                                hintText: 'From',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: WarehouseDateField(
                                controller: toCtrl,
                                hintText: 'To',
                              ),
                            ),
                            const SizedBox(width: 8),
                            PrimaryActionButton(
                              expanded: false,
                              height: 44,
                              label: 'Apply',
                              onPressed: () {
                                setModalState(() {
                                  future = sl<GetInventoryHistoryDetail>()(
                                    InventoryHistoryParams(
                                      itemId: item.id,
                                      from: fromCtrl.text.trim().isEmpty
                                          ? null
                                          : fromCtrl.text.trim(),
                                      to: toCtrl.text.trim().isEmpty
                                          ? null
                                          : toCtrl.text.trim(),
                                    ),
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (snapshot.connectionState == ConnectionState.waiting ||
                          !snapshot.hasData)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else
                        snapshot.data!.fold(
                          onFailure: (f) =>
                              Text(f.message, style: AppTypography.meta),
                          onSuccess: (detail) {
                            if (activeTab == 1) {
                              final usage = List<DateWiseUsageItem>.from(
                                detail.dateWiseUsage,
                              )..sort((a, b) => _compareDatesDesc(a.date, b.date));
                              if (usage.isEmpty) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 20),
                                  child: Text(
                                    'No date-wise usage recorded in this range.',
                                    style: AppTypography.meta,
                                  ),
                                );
                              }
                              return Flexible(
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Date',
                                                style: AppTypography.meta
                                                    .copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              'Total Used (gm)',
                                              style:
                                                  AppTypography.meta.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      for (final u in usage) ...[
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  formatDisplayDate(u.date),
                                                  style:
                                                      AppTypography.cardTitle,
                                                ),
                                              ),
                                              Text(
                                                fmtDirectGrams(u.totalUsedGm),
                                                style: AppTypography
                                                    .cardQuantity
                                                    .copyWith(
                                                  fontSize: 13.5,
                                                  color: AppColors.accentOrange,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Divider(
                                          height: 1,
                                          color: Color(0xFFF1F3F6),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryTint,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'TOTAL',
                                                style: AppTypography.cardTitle
                                                    .copyWith(
                                                  color: AppColors.accentOrange,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              fmtDirectGrams(
                                                detail
                                                    .dateWiseTotal.totalUsedGm,
                                              ),
                                              style: AppTypography.cardQuantity
                                                  .copyWith(
                                                fontSize: 14.5,
                                                color: AppColors.accentOrange,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final entries = List<InventoryHistoryEntry>.from(
                              detail.history,
                            )..sort(
                                (a, b) {
                                  final cmp = _compareDatesDesc(
                                    a.createdAt,
                                    b.createdAt,
                                  );
                                  return cmp != 0 ? cmp : b.id.compareTo(a.id);
                                },
                              );
                            final batches = List<InventoryStockBatch>.from(
                              detail.batches,
                            )..sort(
                                (a, b) {
                                  final cmp = _compareDatesDesc(
                                    a.entryDate,
                                    b.entryDate,
                                  );
                                  return cmp != 0 ? cmp : b.id.compareTo(a.id);
                                },
                              );
                            if (entries.isEmpty && batches.isEmpty) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 20),
                                child: Text(
                                  'No stock movements recorded yet.',
                                  style: AppTypography.meta,
                                ),
                              );
                            }
                            return Flexible(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (batches.isNotEmpty) ...[
                                      Text(
                                        'PI Purchase Batches (${batches.length})',
                                        style: AppTypography.fieldLabel,
                                      ),
                                      const SizedBox(height: 6),
                                      ...batches.map(
                                        (b) => Container(
                                          margin:
                                              const EdgeInsets.only(bottom: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      [
                                                        if (b.challanNo
                                                            .isNotEmpty)
                                                          b.challanNo
                                                        else
                                                          'Batch #${b.id}',
                                                        if (b.entryDate
                                                            .isNotEmpty)
                                                          formatDisplayDate(
                                                            b.entryDate,
                                                          ),
                                                      ].join(' · '),
                                                      style: AppTypography
                                                          .cardTitle,
                                                    ),
                                                    if (b.supplierName
                                                            .isNotEmpty ||
                                                        b.rate > 0)
                                                      Text(
                                                        [
                                                          if (b.supplierName
                                                              .isNotEmpty)
                                                            b.supplierName,
                                                          if (b.rate > 0)
                                                            '₹${b.rate.toStringAsFixed(2)}/${b.unitFormat}',
                                                        ].join(' · '),
                                                        style:
                                                            AppTypography.meta,
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              StatusPill(
                                                label: isAlloy
                                                    ? '${fmtGrams(b.remainingQty)} / ${fmtGrams(b.initialQty)}'
                                                    : '${StockModeX.formatDecimal(b.remainingQty)} / ${StockModeX.formatDecimal(b.initialQty)} ${b.unitFormat}',
                                                tone: b.remainingQty > 0
                                                    ? StatusTone.success
                                                    : StatusTone.neutral,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    if (entries.isNotEmpty)
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: DataTable(
                                          columnSpacing: 14,
                                          horizontalMargin: 8,
                                          headingRowHeight: 34,
                                          dataRowMinHeight: 36,
                                          dataRowMaxHeight: 52,
                                          headingTextStyle:
                                              AppTypography.meta.copyWith(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                          dataTextStyle:
                                              AppTypography.meta.copyWith(
                                            fontSize: 11,
                                            color: AppColors.textPrimary,
                                          ),
                                          columns: [
                                            const DataColumn(
                                              label: Text('Date'),
                                            ),
                                            const DataColumn(
                                              label: Text('Action'),
                                            ),
                                            DataColumn(
                                              label: Text(
                                                isAlloy
                                                    ? 'Change (gm)'
                                                    : 'Change',
                                              ),
                                            ),
                                            DataColumn(
                                              label: Text(
                                                isAlloy
                                                    ? 'Balance (KG)'
                                                    : 'Balance',
                                              ),
                                            ),
                                            const DataColumn(
                                              label: Text('Ref / Note'),
                                            ),
                                            const DataColumn(
                                              label: Text('User'),
                                            ),
                                          ],
                                          rows: entries.map((e) {
                                            final sign =
                                                e.qtyChange >= 0 ? '+' : '';
                                            final changeText = isAlloy
                                                ? '$sign${fmtGrams(e.qtyChange)}'
                                                : '$sign${StockModeX.formatDecimal(e.qtyChange)}';
                                            return DataRow(
                                              cells: [
                                                DataCell(
                                                  Text(
                                                    e.createdAt.isEmpty
                                                        ? '-'
                                                        : _formatDateOnly(
                                                            e.createdAt,
                                                          ),
                                                  ),
                                                ),
                                                DataCell(Text(e.actionLabel)),
                                                DataCell(
                                                  Text(
                                                    changeText,
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: e.qtyChange >= 0
                                                          ? AppColors.success
                                                          : AppColors.critical,
                                                    ),
                                                  ),
                                                ),
                                                DataCell(
                                                  Text(
                                                    isAlloy
                                                        ? '${StockModeX.formatDecimal(e.balanceAfter)} KG'
                                                        : StockModeX
                                                            .formatDecimal(
                                                            e.balanceAfter,
                                                          ),
                                                  ),
                                                ),
                                                DataCell(
                                                  Text(
                                                    [
                                                      if (e.refLabel.isNotEmpty)
                                                        e.refLabel,
                                                      if (e.note.isNotEmpty)
                                                        e.note,
                                                    ].join(' · '),
                                                  ),
                                                ),
                                                DataCell(
                                                  Text(
                                                    e.fullName.isEmpty
                                                        ? '-'
                                                        : e.fullName,
                                                  ),
                                                ),
                                              ],
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      fromCtrl.dispose();
      toCtrl.dispose();
    });
  }

  Future<void> _openAdjustSheet(InventoryStockItem item) async {
    final bloc = context.read<InventoryBloc>();
    UserSession? session;
    try {
      session = context.read<AuthBloc>().state.session;
    } catch (_) {}
    final canAddStock =
        session == null || session.hasAccess(PageAccessKey.inventory);
    String direction = canAddStock ? 'add' : 'minus';
    final qtyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () =>
          qtyCtrl.text.trim().isNotEmpty || noteCtrl.text.trim().isNotEmpty,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarehouseSheetHeader(
                    title: 'Adjust ${item.name}',
                    subtitle: 'Current: ${item.formattedStock}',
                    onClose: () => Navigator.of(sheetContext).maybePop(),
                  ),
                  const SizedBox(height: 12),
                  if (canAddStock)
                    SegmentedFilterBar<String>(
                      selected: direction,
                      onSelected: (v) => setModalState(() => direction = v),
                      items: const [
                        FilterSegmentItem(
                          value: 'add',
                          label: 'Add Stock (+)',
                        ),
                        FilterSegmentItem(
                          value: 'minus',
                          label: 'Deduct (-)',
                        ),
                      ],
                    )
                  else
                    const StatusPill(
                      label: 'Outward Stock Deduct Shortcut (-)',
                      tone: StatusTone.warning,
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyCtrl,
                    style: AppTypography.searchInput,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      isDense: true,
                      hintText: 'Quantity (${item.unitFormat})',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    style: AppTypography.searchInput,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      isDense: true,
                      hintText: 'Reason / note (optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'Cancel',
                          onPressed: () =>
                              Navigator.of(sheetContext).maybePop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryActionButton(
                          label: 'Apply',
                          onPressed: () {
                            final qty =
                                double.tryParse(qtyCtrl.text.trim()) ?? 0;
                            bloc.add(
                              InventoryAdjusted(
                                itemId: item.id,
                                direction: direction,
                                qty: qty,
                                note: noteCtrl.text,
                              ),
                            );
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: MultiBlocListener(
            listeners: [
              BlocListener<InventoryBloc, InventoryState>(
                listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
                listener: (context, state) {
                  if (state.bannerTitle != null) {
                    showWarehouseSuccessBanner(
                      context,
                      title: state.bannerTitle!,
                      subtitle: 'Inventory synced',
                    );
                    widget.onDataMutated?.call();
                  }
                },
              ),
              BlocListener<InventoryBloc, InventoryState>(
                listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
                listener: (context, state) {
                  if (state.errorMessage != null) {
                    showWarehouseAlertBanner(
                      context,
                      title: 'Inventory Alert',
                      subtitle: state.errorMessage!,
                    );
                  }
                },
              ),
            ],
            child: BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                final filtered = state.filteredItems.where((item) {
                  if (_stockStatusFilter == 'in_stock' && item.stockQty <= 0) {
                    return false;
                  }
                  if (_stockStatusFilter == 'low_stock' &&
                      (item.stockQty <= 0 || item.stockQty > 5)) {
                    return false;
                  }
                  if (_stockStatusFilter == 'out_of_stock' &&
                      item.stockQty > 0) {
                    return false;
                  }
                  if (_unitFilter != 'all' &&
                      item.unitFormat.toUpperCase() != _unitFilter) {
                    return false;
                  }
                  return true;
                }).toList()
                  ..sort((a, b) {
                    final cmp = _compareDatesDesc(a.lastMovedAt, b.lastMovedAt);
                    return cmp != 0 ? cmp : b.id.compareTo(a.id);
                  });

                return Column(
                  children: [
                    WarehouseSubPageHeader(
                      title: 'Inventory',
                      subtitle: 'Tap item name to view stock history ledger',
                      onOpenProfile: widget.onOpenProfile,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async {
                          context
                              .read<InventoryBloc>()
                              .add(const InventoryLoaded());
                        },
                        child: ListView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            12,
                            AppSpacing.lg,
                            28,
                          ),
                          children: [
                            WarehouseSearchBar(
                              controller: _searchCtrl,
                              hintText: 'Search stock item or unit',
                              onChanged: (q) => context
                                  .read<InventoryBloc>()
                                  .add(InventorySearchChanged(q)),
                              onClear: () => context
                                  .read<InventoryBloc>()
                                  .add(const InventorySearchChanged('')),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SegmentedFilterBar<ItemType>(
                              selected: state.type,
                              onSelected: (type) => context
                                  .read<InventoryBloc>()
                                  .add(InventoryTypeChanged(type)),
                              items: const [
                                FilterSegmentItem(
                                  value: ItemType.supplier,
                                  label: 'PI Items (Supplier)',
                                ),
                                FilterSegmentItem(
                                  value: ItemType.customer,
                                  label: 'Customer Items',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'STOCK STATUS',
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      WarehouseSearchableDropdown<String>(
                                        compact: true,
                                        value: _stockStatusFilter,
                                        hintText: 'All Stock',
                                        sheetTitle: 'Stock Status',
                                        searchHint: 'Search stock status...',
                                        icon: LucideGlyph.warehouse,
                                        allowClear:
                                            _stockStatusFilter != 'all',
                                        options: const [
                                          SearchableDropdownOption(
                                            value: 'all',
                                            label: 'All Stock',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'in_stock',
                                            label: 'In Stock (> 0)',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'low_stock',
                                            label: 'Low Stock (≤ 5)',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'out_of_stock',
                                            label: 'Out of Stock (≤ 0)',
                                          ),
                                        ],
                                        onChanged: (v) => setState(
                                          () =>
                                              _stockStatusFilter = v ?? 'all',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'UNIT',
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      WarehouseSearchableDropdown<String>(
                                        compact: true,
                                        value: _unitFilter,
                                        hintText: 'All Units',
                                        sheetTitle: 'Unit',
                                        searchHint: 'Search unit...',
                                        icon: LucideGlyph.boxes,
                                        allowClear: _unitFilter != 'all',
                                        options: const [
                                          SearchableDropdownOption(
                                            value: 'all',
                                            label: 'All Units',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'KG',
                                            label: 'KG',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'PCS',
                                            label: 'PCS',
                                          ),
                                        ],
                                        onChanged: (v) => setState(
                                          () => _unitFilter = v ?? 'all',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (state.status == InventoryLoadStatus.loading &&
                                state.items.isEmpty)
                              const WarehouseListSkeleton(
                                showActionButton: false,
                              )
                            else if (state.status ==
                                InventoryLoadStatus.failure)
                              WarehouseErrorCard(
                                title: 'Could not load inventory',
                                subtitle:
                                    state.errorMessage ?? 'Check connection.',
                                onRetry: () => context
                                    .read<InventoryBloc>()
                                    .add(const InventoryLoaded()),
                              )
                            else if (filtered.isEmpty)
                              WarehouseEmptyCard(
                                title: 'No inventory items',
                                subtitle: 'Try another search or switch tab.',
                                actionLabel: 'Reload',
                                onAction: () => context
                                    .read<InventoryBloc>()
                                    .add(const InventoryLoaded()),
                              )
                            else
                              ...filtered.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: WarehouseCard(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            onTap: () =>
                                                _openStockHistory(item),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 4,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    style: AppTypography
                                                        .cardTitle
                                                        .copyWith(
                                                      color: AppColors.primary,
                                                      decoration: TextDecoration
                                                          .underline,
                                                      decorationColor: AppColors
                                                          .primary
                                                          .withValues(
                                                              alpha: 0.45),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${item.txCount} txns${item.lastMovedAt.isNotEmpty ? ' · ${_formatDateOnly(item.lastMovedAt)}' : ''}',
                                                    style: AppTypography.meta,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        StatusPill(
                                          label: item.formattedStock,
                                          tone: item.stockQty > 0
                                              ? StatusTone.success
                                              : StatusTone.critical,
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          tooltip: 'Adjust Stock',
                                          onPressed: () =>
                                              _openAdjustSheet(item),
                                          icon: const AppLucideIcon(
                                            LucideGlyph.slidersHorizontal,
                                            size: 18,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTabButton extends StatelessWidget {
  const _HistoryTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.homeInk : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: AppTypography.button.copyWith(
            fontSize: 12.5,
            color: selected ? Colors.white : AppColors.homeMuted,
          ),
        ),
      ),
    );
  }
}
