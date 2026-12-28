import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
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
  });

  final VoidCallback? onDataMutated;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openStockHistory(InventoryStockItem item) async {
    await showWarehouseBottomSheet<void>(
      context: context,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      builder: (sheetContext) {
        return FutureBuilder(
          future: sl<GetInventoryHistoryDetail>()(item.id),
          builder: (context, snapshot) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.78,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarehouseSheetHeader(
                    title: '${item.name} · Stock History',
                    subtitle: 'Current Balance: ${item.formattedStock}',
                    onClose: () => Navigator.of(sheetContext).maybePop(),
                  ),
                  const SizedBox(height: 10),
                      if (!snapshot.hasData)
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
                          onFailure: (f) => Text(f.message, style: AppTypography.meta),
                          onSuccess: (detail) {
                            final entries = detail.history;
                            final batches = detail.batches;
                            if (entries.isEmpty && batches.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 20),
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
                                          margin: const EdgeInsets.only(bottom: 6),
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
                                                          b.entryDate,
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
                                                label:
                                                    '${StockModeX.formatDecimal(b.remainingQty)} / ${StockModeX.formatDecimal(b.initialQty)} ${b.unitFormat}',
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
                                          columns: const [
                                            DataColumn(label: Text('Action')),
                                            DataColumn(label: Text('Change')),
                                            DataColumn(label: Text('Balance')),
                                            DataColumn(label: Text('Ref / Note')),
                                            DataColumn(label: Text('User')),
                                          ],
                                          rows: entries.map((e) {
                                            final sign =
                                                e.qtyChange >= 0 ? '+' : '';
                                            return DataRow(
                                              cells: [
                                                DataCell(Text(e.actionLabel)),
                                                DataCell(
                                                  Text(
                                                    '$sign${StockModeX.formatDecimal(e.qtyChange)}',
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
                                                    StockModeX.formatDecimal(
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
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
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
                final filtered = state.filteredItems;

                return Column(
                  children: [
                    WarehouseDarkAppBar(
                      padding: const EdgeInsets.fromLTRB(12, 12, 20, 20),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Inventory',
                                    style: AppTypography.screenTitle),
                                Text(
                                  'Tap item name to view stock history ledger',
                                  style: AppTypography.appBarSubtitle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
                                                    '${item.txCount} txns${item.lastMovedAt.isNotEmpty ? ' · ${item.lastMovedAt}' : ''}',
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
