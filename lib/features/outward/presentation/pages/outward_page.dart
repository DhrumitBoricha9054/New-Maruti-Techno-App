import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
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
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';

class OutwardPage extends StatefulWidget {
  const OutwardPage({
    super.key,
    required this.hubName,
    required this.onDataMutated,
  });

  final String hubName;
  final VoidCallback onDataMutated;

  @override
  State<OutwardPage> createState() => _OutwardPageState();
}

class _OutwardPageState extends State<OutwardPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openOrderDetail(OutwardOrder order) {
    showModalBottomSheet<void>(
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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.outwardNo,
                    style: AppTypography.recordId.copyWith(fontSize: 12),
                  ),
                  Text(order.customerName, style: AppTypography.sectionTitle),
                  Text(
                    'Date: ${order.entryDate}${order.note.isNotEmpty ? ' · ${order.note}' : ''}',
                    style: AppTypography.meta,
                  ),
                  const SizedBox(height: 16),
                  Text('Dispatched Items & Batch Allocations',
                      style: AppTypography.fieldLabel),
                  const SizedBox(height: 8),
                  ...order.items.map(
                    (line) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  line.itemName,
                                  style: AppTypography.cardTitle,
                                ),
                              ),
                              Text(
                                '${line.mode.formatQty(line.qty)} ${line.mode.label}',
                                style: AppTypography.cardQuantity,
                              ),
                            ],
                          ),
                          if (line.description.isNotEmpty)
                            Text(line.description, style: AppTypography.meta),
                          if (line.allocations.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: line.allocations
                                  .map(
                                    (alloc) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.infoTint,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${alloc.inwardNo} (${alloc.inwardDate}): ${line.mode.formatQty(alloc.qty)} ${line.mode.label}',
                                        style: AppTypography.badge
                                            .copyWith(color: AppColors.info),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'Delete',
                          onPressed: () async {
                            Navigator.of(sheetContext).pop();
                            final ok = await showWarehouseConfirmDialog(
                              context,
                              title: 'Delete ${order.outwardNo}?',
                              subtitle:
                                  'Restores all allocated quantities back to inward stock.',
                              confirmLabel: 'Delete',
                            );
                            if (ok && mounted) {
                              context
                                  .read<OutwardBloc>()
                                  .add(OutwardOrderDeleted(order.id));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryActionButton(
                          label: 'Edit',
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            showCreateDispatchSheet(context, existing: order);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<OutwardBloc, OutwardState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Outward stock synced',
              );
              widget.onDataMutated();
            }
          },
        ),
        BlocListener<OutwardBloc, OutwardState>(
          listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showWarehouseAlertBanner(
                context,
                title: 'Outward Alert',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<OutwardBloc, OutwardState>(
        builder: (context, state) {
          final filtered = state.filteredOrders;

          return Column(
            children: [
              WarehouseTabHeader(
                title: 'Outward dispatch',
                subtitle:
                    '${state.orders.length} dispatches · ${widget.hubName}',
                onLogoTap: () =>
                    context.read<OutwardBloc>().add(const OutwardOrdersLoaded()),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    context
                        .read<OutwardBloc>()
                        .add(const OutwardOrdersLoaded());
                  },
                  child: ListView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      10,
                      AppSpacing.lg,
                      20,
                    ),
                    children: [
                      WarehouseSearchBar(
                        controller: _searchController,
                        hintText: 'Search outward no, customer or item',
                        onChanged: (q) => context
                            .read<OutwardBloc>()
                            .add(OutwardSearchChanged(q)),
                        onClear: () => context
                            .read<OutwardBloc>()
                            .add(const OutwardSearchChanged('')),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedFilterBar<OutwardModeFilter>(
                        selected: state.filter,
                        onSelected: (f) => context
                            .read<OutwardBloc>()
                            .add(OutwardModeFilterChanged(f)),
                        items: [
                          FilterSegmentItem(
                            value: OutwardModeFilter.all,
                            label: 'All ${state.orders.length}',
                          ),
                          const FilterSegmentItem(
                            value: OutwardModeFilter.pcs,
                            label: 'PCS',
                          ),
                          const FilterSegmentItem(
                            value: OutwardModeFilter.kg,
                            label: 'KG',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.status == OutwardLoadStatus.loading &&
                          state.orders.isEmpty)
                        const WarehouseListSkeleton(showActionButton: false)
                      else if (state.status == OutwardLoadStatus.failure)
                        WarehouseErrorCard(
                          title: 'Could not load outward entries',
                          subtitle:
                              state.errorMessage ?? 'Check your connection.',
                          onRetry: () => context
                              .read<OutwardBloc>()
                              .add(const OutwardOrdersLoaded()),
                        )
                      else if (filtered.isEmpty)
                        WarehouseEmptyCard(
                          title: 'No outward entries found',
                          subtitle: 'Try another outward no or customer.',
                          actionLabel: 'Clear search',
                          onAction: () {
                            _searchController.clear();
                            context.read<OutwardBloc>()
                              ..add(const OutwardSearchChanged(''))
                              ..add(const OutwardModeFilterChanged(
                                  OutwardModeFilter.all));
                          },
                        )
                      else
                        ...filtered.map((order) {
                          final summaryLine = order.items.isEmpty
                              ? order.note
                              : order.items
                                  .map((l) =>
                                      '${l.itemName}: ${l.mode.formatQty(l.qty)} ${l.mode.label}')
                                  .join(' · ');
                          final allocCount = order.items.fold<int>(
                            0,
                            (sum, l) => sum + l.allocations.length,
                          );

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WarehouseCard(
                              onTap: () => _openOrderDetail(order),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      color: AppColors.infoTint,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: const AppLucideIcon(
                                      LucideGlyph.truck,
                                      size: 20,
                                      color: AppColors.info,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          order.customerName,
                                          style: AppTypography.cardTitle,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          summaryLine,
                                          style: AppTypography.meta,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${order.outwardNo} · ${order.entryDate}',
                                          style: AppTypography.recordId,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${order.items.length} line${order.items.length == 1 ? '' : 's'}',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 6),
                                      StatusPill(
                                        label:
                                            '$allocCount batch${allocCount == 1 ? '' : 'es'}',
                                        tone: StatusTone.info,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditableOutwardLine {
  _EditableOutwardLine({
    this.itemId,
    this.mode = StockMode.pcs,
    String qtyText = '',
    String description = '',
  })  : qtyCtrl = TextEditingController(text: qtyText),
        descCtrl = TextEditingController(text: description);

  int? itemId;
  StockMode mode;
  final TextEditingController qtyCtrl;
  final TextEditingController descCtrl;

  void dispose() {
    qtyCtrl.dispose();
    descCtrl.dispose();
  }
}

/// Create / Edit Outward modal querying `GET /api/outward/available`.
Future<void> showCreateDispatchSheet(
  BuildContext context, {
  OutwardOrder? existing,
}) async {
  final outwardBloc = context.read<OutwardBloc>();
  final customerBloc = context.read<CustomerBloc>();
  if (customerBloc.state.customers.isEmpty) {
    customerBloc.add(const CustomersLoaded());
  }

  final now = DateTime.now();
  final today =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  final outwardNoCtrl = TextEditingController(text: existing?.outwardNo ?? '');
  final dateCtrl = TextEditingController(text: existing?.entryDate ?? today);
  final noteCtrl = TextEditingController(text: existing?.note ?? '');

  if (existing == null) {
    sl<GetNextOutwardNumber>()(const NoParams()).then((res) {
      res.fold(
        onFailure: (_) {},
        onSuccess: (nextNo) {
          if (outwardNoCtrl.text.isEmpty) {
            outwardNoCtrl.text = nextNo;
          }
        },
      );
    });
  }

  int? selectedCustomerId = existing?.customerId;
  bool loadingStock = false;
  List<AvailableCustomerStock> availableStock = const [];
  String? stockError;
  String? validationError;

  final lines = <_EditableOutwardLine>[
    if (existing != null)
      ...existing.items.map(
        (l) => _EditableOutwardLine(
          itemId: l.itemId,
          mode: l.mode,
          qtyText: l.mode.formatQty(l.qty),
          description: l.description,
        ),
      )
    else
      _EditableOutwardLine(),
  ];

  Future<void> fetchAvailable(
    int customerId,
    void Function(VoidCallback) setModalState,
  ) async {
    setModalState(() {
      loadingStock = true;
      stockError = null;
    });
    final res = await sl<GetAvailableOutwardStock>()(
      GetAvailableStockParams(
        customerId: customerId,
        excludeOutwardId: existing?.id,
      ),
    );
    res.fold(
      onFailure: (f) => setModalState(() {
        loadingStock = false;
        stockError = f.message;
        availableStock = const [];
      }),
      onSuccess: (list) => setModalState(() {
        loadingStock = false;
        availableStock = list.where((s) => s.hasStock).toList();
      }),
    );
  }

  bool initializedEditFetch = false;

  const fieldStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  const compactPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          if (!initializedEditFetch && selectedCustomerId != null) {
            initializedEditFetch = true;
            Future.microtask(
              () => fetchAvailable(selectedCustomerId!, setModalState),
            );
          }

          return BlocBuilder<CustomerBloc, CustomerState>(
            bloc: customerBloc,
            builder: (modalContext, customerState) {
              final customers = customerState.customers;
              final selectedCustomer = customers.cast<Customer?>().firstWhere(
                    (c) => c?.id == selectedCustomerId,
                    orElse: () => null,
                  );

              final customerItemsMap = <int, CatalogItem>{
                if (selectedCustomer != null)
                  for (final it in selectedCustomer.items) it.id: it,
              };

              final stockByItem = <int, AvailableCustomerStock>{
                for (final s in availableStock) s.itemId: s,
              };

              final inStockIds = availableStock.map((s) => s.itemId).toList();

              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            existing == null
                                ? 'New Outward Dispatch'
                                : 'Edit ${existing.outwardNo}',
                            style: AppTypography.sectionTitle,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: TextField(
                                  controller: outwardNoCtrl,
                                  style: fieldStyle,
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.background,
                                    isDense: true,
                                    contentPadding: compactPadding,
                                    hintText: 'Outward No (auto)',
                                    hintStyle: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 5,
                                child: WarehouseDateField(
                                  controller: dateCtrl,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<int>(
                            initialValue: selectedCustomer?.id,
                            isExpanded: true,
                            style: fieldStyle,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              contentPadding: compactPadding,
                              hintText: 'Select Customer',
                              hintStyle: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textTertiary,
                              ),
                            ),
                            items: customers
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      c.name,
                                      style: fieldStyle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (cid) {
                              if (cid == null) return;
                              setModalState(() {
                                selectedCustomerId = cid;
                                validationError = null;
                                for (final l in lines) {
                                  l.itemId = null;
                                }
                              });
                              fetchAvailable(cid, setModalState);
                            },
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: noteCtrl,
                            style: fieldStyle,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              contentPadding: compactPadding,
                              hintText: 'Dispatch note (optional)',
                              hintStyle: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Items with Available Stock',
                                  style: AppTypography.fieldLabel,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setModalState(
                                    () => lines.add(_EditableOutwardLine()),
                                  );
                                },
                                child: Text(
                                  '+ Add Line',
                                  style: AppTypography.button.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (loadingStock)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: LinearProgressIndicator(
                                color: AppColors.accentOrange,
                              ),
                            ),
                          if (stockError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                stockError!,
                                style: AppTypography.meta
                                    .copyWith(color: AppColors.critical),
                              ),
                            )
                          else if (selectedCustomer != null &&
                              !loadingStock &&
                              inStockIds.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'No available inward stock for ${selectedCustomer.name}.',
                                style: AppTypography.meta
                                    .copyWith(color: AppColors.warning),
                              ),
                            ),
                          ...List.generate(lines.length, (i) {
                            final line = lines[i];
                            final validItemId = inStockIds.contains(line.itemId)
                                ? line.itemId
                                : null;
                            final stock = validItemId != null
                                ? stockByItem[validItemId]
                                : null;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DropdownButtonFormField<int>(
                                          initialValue: validItemId,
                                          isExpanded: true,
                                          style: fieldStyle,
                                          decoration: const InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: compactPadding,
                                            hintText: 'Select available item',
                                            hintStyle: TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                          items: inStockIds.map((id) {
                                            final s = stockByItem[id]!;
                                            final name =
                                                customerItemsMap[id]?.name ??
                                                    'Item #$id';
                                            return DropdownMenuItem(
                                              value: id,
                                              child: Text(
                                                '$name (${s.pcs}p / ${s.kg.toStringAsFixed(3)}kg)',
                                                style: fieldStyle,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (val) {
                                            setModalState(() {
                                              line.itemId = val;
                                              validationError = null;
                                              if (val != null) {
                                                final s = stockByItem[val];
                                                if (s != null) {
                                                  if (s.pcs > 0 && s.kg <= 0) {
                                                    line.mode = StockMode.pcs;
                                                  } else if (s.kg > 0 &&
                                                      s.pcs <= 0) {
                                                    line.mode = StockMode.kg;
                                                  }
                                                }
                                              }
                                            });
                                          },
                                        ),
                                      ),
                                      if (lines.length > 1)
                                        IconButton(
                                          onPressed: () {
                                            setModalState(() {
                                              lines.removeAt(i).dispose();
                                            });
                                          },
                                          icon: const AppLucideIcon(
                                            LucideGlyph.x,
                                            size: 16,
                                            color: AppColors.critical,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (stock != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'In stock: ${stock.pcs} pcs / ${stock.kg.toStringAsFixed(3)} kg',
                                      style: AppTypography.recordId,
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 102,
                                        child: DropdownButtonFormField<StockMode>(
                                          initialValue: line.mode,
                                          isExpanded: true,
                                          style: fieldStyle,
                                          decoration: const InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 12,
                                            ),
                                          ),
                                          items: const [
                                            DropdownMenuItem(
                                              value: StockMode.pcs,
                                              child: Text('PCS', style: fieldStyle),
                                            ),
                                            DropdownMenuItem(
                                              value: StockMode.kg,
                                              child: Text('KG', style: fieldStyle),
                                            ),
                                          ],
                                          onChanged: (m) {
                                            if (m != null) {
                                              setModalState(() {
                                                line.mode = m;
                                                validationError = null;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: line.qtyCtrl,
                                          style: fieldStyle,
                                          keyboardType: TextInputType
                                              .numberWithOptions(
                                            decimal: line.mode == StockMode.kg,
                                          ),
                                          decoration: InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: compactPadding,
                                            hintText: line.mode == StockMode.pcs
                                                ? 'Whole qty'
                                                : 'Weight (kg)',
                                            hintStyle: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: line.descCtrl,
                                    style: fieldStyle,
                                    decoration: const InputDecoration(
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      isDense: true,
                                      contentPadding: compactPadding,
                                      hintText: 'Line description (optional)',
                                      hintStyle: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (validationError != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              validationError!,
                              style: AppTypography.meta.copyWith(
                                color: AppColors.critical,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: SecondaryActionButton(
                                  label: 'Cancel',
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: PrimaryActionButton(
                                  label: existing == null
                                      ? 'Dispatch'
                                      : 'Update Dispatch',
                                  icon: LucideGlyph.truck,
                                  onPressed: () {
                                    if (selectedCustomerId == null ||
                                        selectedCustomerId! <= 0) {
                                      setModalState(() {
                                        validationError =
                                            'Please select a customer.';
                                      });
                                      return;
                                    }
                                    if (dateCtrl.text.trim().isEmpty) {
                                      setModalState(() {
                                        validationError =
                                            'Please select a dispatch date.';
                                      });
                                      return;
                                    }
                                    final inputs = lines
                                        .map(
                                          (l) => OutwardLineInput(
                                            itemId: l.itemId ?? 0,
                                            description: l.descCtrl.text.trim(),
                                            mode: l.mode,
                                            qty: double.tryParse(
                                                    l.qtyCtrl.text.trim()) ??
                                                0,
                                          ),
                                        )
                                        .toList();
                                    for (final input in inputs) {
                                      if (input.itemId <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Please select an available item for each line.';
                                        });
                                        return;
                                      }
                                      if (input.qty <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Quantity must be greater than zero.';
                                        });
                                        return;
                                      }
                                      if (input.mode == StockMode.pcs &&
                                          input.qty !=
                                              input.qty.roundToDouble()) {
                                        setModalState(() {
                                          validationError =
                                              'PCS mode requires whole integer quantities.';
                                        });
                                        return;
                                      }
                                    }

                                    if (existing == null) {
                                      outwardBloc.add(
                                        OutwardOrderCreated(
                                          outwardNo: outwardNoCtrl.text.trim(),
                                          entryDate: dateCtrl.text.trim(),
                                          customerId: selectedCustomerId!,
                                          note: noteCtrl.text.trim(),
                                          items: inputs,
                                        ),
                                      );
                                    } else {
                                      outwardBloc.add(
                                        OutwardOrderUpdated(
                                          id: existing.id,
                                          outwardNo: outwardNoCtrl.text.trim(),
                                          entryDate: dateCtrl.text.trim(),
                                          customerId: selectedCustomerId!,
                                          note: noteCtrl.text.trim(),
                                          items: inputs,
                                        ),
                                      );
                                    }
                                    Navigator.of(sheetContext).pop();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}
