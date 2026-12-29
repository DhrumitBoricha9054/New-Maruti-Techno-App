import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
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
import 'package:flutter_application_1/core/widgets/warehouse_list_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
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
  int? _downloadingPdfId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _downloadOutwardPdf(OutwardOrder order, {bool share = false}) async {
    setState(() => _downloadingPdfId = order.id);
    final result = await sl<PdfDownloadService>().openRemotePdf(
      path: '/api/outward/${order.id}/pdf',
      fileName: '${order.outwardNo}.pdf',
      share: share,
    );
    if (!mounted) return;
    setState(() => _downloadingPdfId = null);
    result.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'PDF Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _shareOutwardLink(OutwardOrder order) async {
    setState(() => _downloadingPdfId = order.id);
    final result = await sl<PdfDownloadService>().createAndSharePdfLink(
      pdfType: 'outward',
      outwardId: order.id,
      shareSubject: '${order.outwardNo} Challan (${order.customerName})',
    );
    if (!mounted) return;
    setState(() => _downloadingPdfId = null);
    result.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'Share Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  void _openOrderDetail(OutwardOrder order) {
    final outwardBloc = context.read<OutwardBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: '${order.outwardNo} · ${order.customerName}',
                subtitle:
                    'Date: ${order.entryDate}${order.note.isNotEmpty ? ' · ${order.note}' : ''}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Share WhatsApp PDF Link',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _shareOutwardLink(order);
                      },
                      icon: const AppLucideIcon(
                        LucideGlyph.share2,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Download Challan PDF',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _downloadOutwardPdf(order);
                      },
                      icon: const AppLucideIcon(
                        LucideGlyph.fileText,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
                  const SizedBox(height: 16),
                  Text('Dispatched Items & Batch Allocations',
                      style: AppTypography.fieldLabel),
                  const SizedBox(height: 8),
                  ...order.items.map((line) {
                    final extras = <String>[
                      if (line.netWeight != null)
                        'Net ${line.netWeight!.toStringAsFixed(3)}kg',
                      if (line.grossWeight != null)
                        'Gross ${line.grossWeight!.toStringAsFixed(3)}kg',
                      if (line.ctnCount != null)
                        'CTN ${StockModeX.formatDecimal(line.ctnCount!)}',
                    ];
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
                                child: Text(
                                  line.itemName,
                                  style: AppTypography.cardTitle,
                                ),
                              ),
                              Text(
                                line.formattedQty,
                                style: AppTypography.cardQuantity.copyWith(
                                  fontSize:
                                      line.mode == StockMode.both ? 12.5 : 16,
                                ),
                              ),
                            ],
                          ),
                          if (line.description.isNotEmpty)
                            Text(line.description, style: AppTypography.meta),
                          if (extras.isNotEmpty)
                            Text(
                              extras.join(' · '),
                              style: AppTypography.meta,
                            ),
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
                                        '${alloc.inwardNo} (${alloc.inwardDate}): ${alloc.formattedForMode(line.mode)}',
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
                    );
                  }),
                  if (order.metalConsumptions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Plating Metal Usage (Internal)',
                      style: AppTypography.fieldLabel,
                    ),
                    const SizedBox(height: 8),
                    ...order.metalConsumptions.map(
                      (m) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: m.isShortage
                              ? AppColors.warningTint
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.process.isNotEmpty
                                        ? '${m.itemName} (${m.process})'
                                        : m.itemName,
                                    style: AppTypography.cardTitle,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${m.qtyKg.toStringAsFixed(6)} ${m.unitFormat} · ₹${m.costAmount.toStringAsFixed(2)} (@ ₹${m.rate.toStringAsFixed(2)}/kg)',
                                    style: AppTypography.meta,
                                  ),
                                ],
                              ),
                            ),
                            if (m.isShortage)
                              const StatusPill(
                                label: 'Shortage',
                                tone: StatusTone.warning,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'PDF',
                          icon: LucideGlyph.download,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _downloadOutwardPdf(order);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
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
                              outwardBloc.add(OutwardOrderDeleted(order.id));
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
                subtitle: '${state.orders.length} dispatches · ${widget.hubName}',
                onLogoTap: () => context
                    .read<OutwardBloc>()
                    .add(const OutwardOrdersLoaded()),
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
                      WarehouseDatePartyFilterBar(
                        searchController: _searchController,
                        searchHint: 'Search outward no, party or item',
                        onSearchChanged: (q) => context
                            .read<OutwardBloc>()
                            .add(OutwardSearchChanged(q)),
                        onSearchClear: () => context
                            .read<OutwardBloc>()
                            .add(const OutwardSearchChanged('')),
                        fromDate: state.fromDate,
                        toDate: state.toDate,
                        selectedPartyId: state.customerId,
                        partyFilterLabel: 'All Customer Parties',
                        parties: context
                            .watch<CustomerBloc>()
                            .state
                            .customerParties
                            .map((c) => (id: c.id, name: c.name))
                            .toList(),
                        onApplyFilters: (from, to, customerId) {
                          context.read<OutwardBloc>().add(
                                OutwardDatePartyFilterUpdated(
                                  fromDate: from,
                                  toDate: to,
                                  customerId: customerId,
                                ),
                              );
                        },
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
                          const FilterSegmentItem(
                            value: OutwardModeFilter.both,
                            label: 'BOTH',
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
                          subtitle: 'Try another outward no or party.',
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
                                  .map((l) => '${l.itemName}: ${l.formattedQty}')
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
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'Download Challan PDF',
                                    onPressed: _downloadingPdfId == order.id
                                        ? null
                                        : () => _downloadOutwardPdf(order),
                                    icon: _downloadingPdfId == order.id
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const AppLucideIcon(
                                            LucideGlyph.fileText,
                                            size: 18,
                                            color: AppColors.primary,
                                          ),
                                  ),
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
    String pcsQtyText = '',
    String kgQtyText = '',
    String netWeightText = '',
    String grossWeightText = '',
    String ctnCountText = '',
    String description = '',
    this.pcsManuallyEdited = false,
  })  : qtyCtrl = TextEditingController(text: qtyText),
        pcsQtyCtrl = TextEditingController(text: pcsQtyText),
        kgQtyCtrl = TextEditingController(text: kgQtyText),
        netWtCtrl = TextEditingController(text: netWeightText),
        grossWtCtrl = TextEditingController(text: grossWeightText),
        ctnCtrl = TextEditingController(text: ctnCountText),
        descCtrl = TextEditingController(text: description);

  int? itemId;
  StockMode mode;
  final TextEditingController qtyCtrl;
  final TextEditingController pcsQtyCtrl;
  final TextEditingController kgQtyCtrl;
  final TextEditingController netWtCtrl;
  final TextEditingController grossWtCtrl;
  final TextEditingController ctnCtrl;
  final TextEditingController descCtrl;
  bool pcsManuallyEdited;

  void dispose() {
    qtyCtrl.dispose();
    pcsQtyCtrl.dispose();
    kgQtyCtrl.dispose();
    netWtCtrl.dispose();
    grossWtCtrl.dispose();
    ctnCtrl.dispose();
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
  String expectedInitialOutwardNo = outwardNoCtrl.text;

  if (existing == null) {
    sl<GetNextOutwardNumber>()(const NoParams()).then((res) {
      res.fold(
        onFailure: (_) {},
        onSuccess: (nextNo) {
          if (outwardNoCtrl.text.isEmpty) {
            outwardNoCtrl.text = nextNo;
            expectedInitialOutwardNo = nextNo;
          }
        },
      );
    });
  }

  int? selectedCustomerId = existing?.customerId;
  bool loadingStock = false;
  List<AvailableCustomerStock> availableStock = const [];
  List<int> openCustomerIds = const [];
  bool fetchedOpenCustomers = false;
  String? stockError;
  String? validationError;

  final lines = <_EditableOutwardLine>[
    if (existing != null)
      ...existing.items.map(
        (l) => _EditableOutwardLine(
          itemId: l.itemId,
          mode: l.mode,
          qtyText: l.mode == StockMode.both ? '' : l.mode.formatQty(l.qty),
          pcsQtyText:
              l.pcsQty > 0 ? StockModeX.formatDecimal(l.pcsQty) : '',
          kgQtyText: l.kgQty > 0 ? l.kgQty.toStringAsFixed(3) : '',
          netWeightText:
              l.netWeight != null ? l.netWeight!.toStringAsFixed(3) : '',
          grossWeightText:
              l.grossWeight != null ? l.grossWeight!.toStringAsFixed(3) : '',
          ctnCountText:
              l.ctnCount != null ? StockModeX.formatDecimal(l.ctnCount!) : '',
          description: l.description,
          pcsManuallyEdited: true,
        ),
      )
    else
      _EditableOutwardLine(),
  ];

  void tryAutoCalcPcs(
    _EditableOutwardLine line,
    Map<int, CatalogItem> customerItemsMap,
  ) {
    if (line.pcsManuallyEdited || line.itemId == null) return;
    final pickedItem = customerItemsMap[line.itemId];
    if (pickedItem == null || pickedItem.weight <= 0) return;
    final netKg = double.tryParse(line.netWtCtrl.text.trim()) ?? 0;
    final calcPcs = StockModeX.autoCalcPcsFromNetWeightKg(
      netWeightKg: netKg,
      itemWeightGm: pickedItem.weight,
    );
    if (calcPcs == null) return;
    final formatted = StockModeX.formatDecimal(calcPcs);
    if (line.mode == StockMode.both) {
      line.pcsQtyCtrl.text = formatted;
    } else if (line.mode == StockMode.pcs) {
      line.qtyCtrl.text = formatted;
    }
  }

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

  final fieldStyle = AppTypography.searchInput.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  const compactPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);

  final initialDate = dateCtrl.text;
  final initialNote = noteCtrl.text;
  final initialCustomerId = selectedCustomerId;
  final initialLineCount = lines.length;
  final initialLineSnapshots = lines
      .map(
        (l) =>
            '${l.itemId}:${l.mode.name}:${l.qtyCtrl.text}:${l.pcsQtyCtrl.text}:${l.kgQtyCtrl.text}:${l.netWtCtrl.text}:${l.grossWtCtrl.text}:${l.ctnCtrl.text}:${l.descCtrl.text}',
      )
      .toList();

  bool hasUnsavedOutwardChanges() {
    if (outwardNoCtrl.text != expectedInitialOutwardNo ||
        dateCtrl.text != initialDate ||
        noteCtrl.text != initialNote ||
        selectedCustomerId != initialCustomerId ||
        lines.length != initialLineCount) {
      return true;
    }
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      final snap =
          '${l.itemId}:${l.mode.name}:${l.qtyCtrl.text}:${l.pcsQtyCtrl.text}:${l.kgQtyCtrl.text}:${l.netWtCtrl.text}:${l.grossWtCtrl.text}:${l.ctnCtrl.text}:${l.descCtrl.text}';
      if (snap != initialLineSnapshots[i]) return true;
    }
    return false;
  }

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: hasUnsavedOutwardChanges,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          if (!initializedEditFetch && selectedCustomerId != null) {
            initializedEditFetch = true;
            Future.microtask(
              () => fetchAvailable(selectedCustomerId!, setModalState),
            );
          }
          if (!fetchedOpenCustomers) {
            fetchedOpenCustomers = true;
            sl<GetOpenOutwardCustomerIds>()(const NoParams()).then((res) {
              res.fold(
                onFailure: (_) {},
                onSuccess: (ids) {
                  if (modalContext.mounted) {
                    setModalState(() => openCustomerIds = ids);
                  }
                },
              );
            });
          }

          return BlocBuilder<CustomerBloc, CustomerState>(
            bloc: customerBloc,
            builder: (modalContext, customerState) {
              // Strictly customer parties only per API rule; prioritize open-stock customers.
              final openSet = openCustomerIds.toSet();
              final customerParties = [...customerState.customerParties]
                ..sort((a, b) {
                  final aOpen = openSet.contains(a.id) ? 0 : 1;
                  final bOpen = openSet.contains(b.id) ? 0 : 1;
                  if (aOpen != bOpen) return aOpen.compareTo(bOpen);
                  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
                });
              final selectedCustomer =
                  customerParties.cast<Customer?>().firstWhere(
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

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WarehouseSheetHeader(
                      title: existing == null
                          ? 'New Outward Dispatch'
                          : 'Edit ${existing.outwardNo}',
                      onClose: () => Navigator.of(sheetContext).maybePop(),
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
                              hintText: 'Select Customer Party',
                              hintStyle: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textTertiary,
                              ),
                            ),
                            items: customerParties
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      openSet.contains(c.id)
                                          ? '${c.name} · Open Stock'
                                          : c.name,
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
                                            final item = customerItemsMap[id];
                                            final name =
                                                item?.name ?? 'Item #$id';
                                            final wtHint =
                                                item != null && item.weight > 0
                                                    ? ' · ${item.weight.toStringAsFixed(3)} gm/pc'
                                                    : '';
                                            final summary = [
                                              if (s.pcs > 0)
                                                '${StockModeX.formatDecimal(s.pcs)}p',
                                              if (s.kg > 0)
                                                '${s.kg.toStringAsFixed(3)}kg',
                                              if (s.netWeight > 0)
                                                'Net ${s.netWeight.toStringAsFixed(3)}kg',
                                              if (s.bothPcs > 0 || s.bothKg > 0)
                                                'B:${StockModeX.formatDecimal(s.bothPcs)}p/${s.bothKg.toStringAsFixed(2)}kg',
                                            ].join(' · ');
                                            return DropdownMenuItem(
                                              value: id,
                                              child: Text(
                                                '$name$wtHint ($summary)',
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
                                                  if (s.bothPcs > 0 &&
                                                      s.pcs <= 0 &&
                                                      s.kg <= 0) {
                                                    line.mode = StockMode.both;
                                                  } else if (s.pcs > 0 &&
                                                      s.kg <= 0 &&
                                                      s.bothPcs <= 0) {
                                                    line.mode = StockMode.pcs;
                                                  } else if (s.kg > 0 &&
                                                      s.pcs <= 0 &&
                                                      s.bothKg <= 0) {
                                                    line.mode = StockMode.kg;
                                                  }
                                                }
                                              }
                                              tryAutoCalcPcs(
                                                line,
                                                customerItemsMap,
                                              );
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
                                      'Stock: ${StockModeX.formatDecimal(stock.pcs)} pcs · ${stock.kg.toStringAsFixed(3)} kg${stock.netWeight > 0 ? ' · Net ${stock.netWeight.toStringAsFixed(3)} kg' : ''} · Both: ${StockModeX.formatDecimal(stock.bothPcs)} pcs / ${stock.bothKg.toStringAsFixed(3)} kg',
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
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 12,
                                            ),
                                          ),
                                          items: [
                                            DropdownMenuItem(
                                              value: StockMode.pcs,
                                              child: Text('PCS', style: fieldStyle),
                                            ),
                                            DropdownMenuItem(
                                              value: StockMode.kg,
                                              child: Text('KG', style: fieldStyle),
                                            ),
                                            DropdownMenuItem(
                                              value: StockMode.both,
                                              child:
                                                  Text('BOTH', style: fieldStyle),
                                            ),
                                          ],
                                          onChanged: (m) {
                                            if (m != null) {
                                              setModalState(() {
                                                line.mode = m;
                                                validationError = null;
                                                tryAutoCalcPcs(
                                                  line,
                                                  customerItemsMap,
                                                );
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (line.mode == StockMode.both) ...[
                                        Expanded(
                                          child: TextField(
                                            controller: line.pcsQtyCtrl,
                                            style: fieldStyle,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            onChanged: (val) {
                                              line.pcsManuallyEdited =
                                                  val.trim().isNotEmpty;
                                            },
                                            decoration: const InputDecoration(
                                              filled: true,
                                              fillColor: AppColors.surface,
                                              isDense: true,
                                              contentPadding: compactPadding,
                                              hintText: 'PCS qty',
                                              hintStyle: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textTertiary,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: TextField(
                                            controller: line.kgQtyCtrl,
                                            style: fieldStyle,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration: const InputDecoration(
                                              filled: true,
                                              fillColor: AppColors.surface,
                                              isDense: true,
                                              contentPadding: compactPadding,
                                              hintText: 'KG qty',
                                              hintStyle: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textTertiary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ] else
                                        Expanded(
                                          child: TextField(
                                            controller: line.qtyCtrl,
                                            style: fieldStyle,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            onChanged: line.mode == StockMode.pcs
                                                ? (val) {
                                                    line.pcsManuallyEdited =
                                                        val.trim().isNotEmpty;
                                                  }
                                                : null,
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor: AppColors.surface,
                                              isDense: true,
                                              contentPadding: compactPadding,
                                              hintText:
                                                  line.mode == StockMode.pcs
                                                      ? 'PCS qty'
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
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: line.netWtCtrl,
                                          style: fieldStyle,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          onChanged: (_) => tryAutoCalcPcs(
                                            line,
                                            customerItemsMap,
                                          ),
                                          decoration: const InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: compactPadding,
                                            hintText: 'Net Wt (kg)',
                                            hintStyle: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: TextField(
                                          controller: line.grossWtCtrl,
                                          style: fieldStyle,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          decoration: const InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: compactPadding,
                                            hintText: 'Gross Wt (kg)',
                                            hintStyle: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: TextField(
                                          controller: line.ctnCtrl,
                                          style: fieldStyle,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          decoration: const InputDecoration(
                                            filled: true,
                                            fillColor: AppColors.surface,
                                            isDense: true,
                                            contentPadding: compactPadding,
                                            hintText: 'CTN',
                                            hintStyle: TextStyle(
                                              fontSize: 12,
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
                                      Navigator.of(sheetContext).maybePop(),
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
                                            'Please select a customer party.';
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

                                    final inputs = <OutwardLineInput>[];
                                    for (final l in lines) {
                                      final itemId = l.itemId ?? 0;
                                      if (itemId <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Please select an available item for each line.';
                                        });
                                        return;
                                      }
                                      final pcsVal = double.tryParse(
                                              l.pcsQtyCtrl.text.trim()) ??
                                          0.0;
                                      final kgVal = double.tryParse(
                                              l.kgQtyCtrl.text.trim()) ??
                                          0.0;
                                      final qtyVal = double.tryParse(
                                              l.qtyCtrl.text.trim()) ??
                                          0.0;
                                      if (l.mode == StockMode.both) {
                                        if (pcsVal <= 0 || kgVal <= 0) {
                                          setModalState(() {
                                            validationError =
                                                'BOTH mode requires both PCS and KG > 0.';
                                          });
                                          return;
                                        }
                                      } else if (qtyVal <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Quantity must be greater than zero.';
                                        });
                                        return;
                                      }
                                      inputs.add(
                                        OutwardLineInput(
                                          itemId: itemId,
                                          description: l.descCtrl.text.trim(),
                                          mode: l.mode,
                                          qty: l.mode == StockMode.both
                                              ? pcsVal
                                              : qtyVal,
                                          pcsQty: pcsVal,
                                          kgQty: kgVal,
                                          netWeight: double.tryParse(
                                            l.netWtCtrl.text.trim(),
                                          ),
                                          grossWeight: double.tryParse(
                                            l.grossWtCtrl.text.trim(),
                                          ),
                                          ctnCount: double.tryParse(
                                            l.ctnCtrl.text.trim(),
                                          ),
                                        ),
                                      );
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
              );
            },
          );
        },
      );
    },
  );
}
