import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/swipe_action_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_list_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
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
    this.onOpenProfile,
  });

  final String hubName;
  final VoidCallback onDataMutated;
  final VoidCallback? onOpenProfile;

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
      fallbackPdfPath: '/api/outward/${order.id}/pdf',
      fallbackFileName: '${order.outwardNo}.pdf',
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
                    'Date: ${formatDisplayDate(order.entryDate)}${order.note.isNotEmpty ? ' · ${order.note}' : ''}',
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
                                        '${alloc.inwardNo} (${formatDisplayDate(alloc.inwardDate)}): ${alloc.formattedForMode(line.mode)}',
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
                onOpenProfile: widget.onOpenProfile,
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
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      10,
                      AppSpacing.lg,
                      MediaQuery.paddingOf(context).bottom + 104,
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
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SwipeActionCard(
                              onEdit: () => showCreateDispatchSheet(
                                context,
                                existing: order,
                              ),
                              onDelete: () async {
                                final outwardBloc = context.read<OutwardBloc>();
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
                              child: WarehouseCard(
                                onTap: () => _openOrderDetail(order),
                                padding: const EdgeInsets.all(15),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.infoTint,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: const AppLucideIcon(
                                      LucideGlyph.arrowUpRight,
                                      size: 19,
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
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              AppTypography.cardTitle.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${order.outwardNo} · ${formatDisplayDate(order.entryDate)}',
                                          style:
                                              AppTypography.recordId.copyWith(
                                            fontSize: 11.5,
                                            color: AppColors.accentOrange,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: _downloadingPdfId == order.id
                                        ? null
                                        : () => _downloadOutwardPdf(order),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryTint,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: _downloadingPdfId == order.id
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.accentOrange,
                                              ),
                                            )
                                          : const AppLucideIcon(
                                              LucideGlyph.fileText,
                                              size: 17,
                                              color: AppColors.accentOrange,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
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
    String pcsQtyText = '',
    String netWeightText = '',
    String grossWeightText = '',
    String ctnCountText = '',
    String description = '',
    this.pcsManuallyEdited = false,
  })  : pcsQtyCtrl = TextEditingController(text: pcsQtyText),
        netWtCtrl = TextEditingController(text: netWeightText),
        grossWtCtrl = TextEditingController(text: grossWeightText),
        ctnCtrl = TextEditingController(text: ctnCountText),
        descCtrl = TextEditingController(text: description);

  int? itemId;
  final TextEditingController pcsQtyCtrl;
  final TextEditingController netWtCtrl;
  final TextEditingController grossWtCtrl;
  final TextEditingController ctnCtrl;
  final TextEditingController descCtrl;
  bool pcsManuallyEdited;

  void dispose() {
    pcsQtyCtrl.dispose();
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
        (l) {
          final existingPcs = l.pcsQty > 0 ? l.pcsQty : l.qty;
          return _EditableOutwardLine(
            itemId: l.itemId,
            pcsQtyText:
                existingPcs > 0 ? StockModeX.formatDecimal(existingPcs) : '',
            netWeightText:
                l.netWeight != null ? l.netWeight!.toStringAsFixed(3) : '',
            grossWeightText:
                l.grossWeight != null ? l.grossWeight!.toStringAsFixed(3) : '',
            ctnCountText: l.ctnCount != null
                ? StockModeX.formatDecimal(l.ctnCount!)
                : '',
            description: l.description,
            pcsManuallyEdited: true,
          );
        },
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
    line.pcsQtyCtrl.text = StockModeX.formatDecimal(calcPcs);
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
            '${l.itemId}:${l.pcsQtyCtrl.text}:${l.netWtCtrl.text}:${l.grossWtCtrl.text}:${l.ctnCtrl.text}:${l.descCtrl.text}',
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
          '${l.itemId}:${l.pcsQtyCtrl.text}:${l.netWtCtrl.text}:${l.grossWtCtrl.text}:${l.ctnCtrl.text}:${l.descCtrl.text}';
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
                          WarehouseSearchableDropdown<int>(
                            value: selectedCustomer?.id,
                            hintText: 'Select Customer Party',
                            sheetTitle: 'Customer Party',
                            searchHint: 'Search customer...',
                            icon: LucideGlyph.users,
                            allowClear: false,
                            options: customerParties
                                .map(
                                  (c) => SearchableDropdownOption<int>(
                                    value: c.id,
                                    label: openSet.contains(c.id)
                                        ? '${c.name} · Open Stock'
                                        : c.name,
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
                                        child: WarehouseSearchableDropdown<int>(
                                          value: validItemId,
                                          hintText: 'Select available item',
                                          sheetTitle: 'Available Stock Item',
                                          searchHint: 'Search item...',
                                          icon: LucideGlyph.package,
                                          allowClear: false,
                                          options: inStockIds.map((id) {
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
                                                '${StockModeX.formatDecimal(s.pcs)} pcs',
                                              if (s.kg > 0)
                                                '${s.kg.toStringAsFixed(3)} kg',
                                            ].join(' · ');
                                            return SearchableDropdownOption<
                                                int>(
                                              value: id,
                                              label:
                                                  '$name$wtHint ($summary)',
                                            );
                                          }).toList(),
                                          onChanged: (val) {
                                            setModalState(() {
                                              line.itemId = val;
                                              validationError = null;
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
                                      'Stock: ${StockModeX.formatDecimal(stock.pcs)} pcs · ${stock.kg.toStringAsFixed(3)} kg',
                                      style: AppTypography.recordId,
                                    ),
                                  ],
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
                                            hintText: 'Net Wt (kg) *',
                                            hintStyle: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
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
                                            hintText: 'PCS qty *',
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
                                  Row(
                                    children: [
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
                                      const SizedBox(width: 8),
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
                                      final netWtVal = double.tryParse(
                                              l.netWtCtrl.text.trim()) ??
                                          0.0;
                                      final rawGross = double.tryParse(
                                        l.grossWtCtrl.text.trim(),
                                      );
                                      final rawCtn = double.tryParse(
                                        l.ctnCtrl.text.trim(),
                                      );
                                      if (pcsVal <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'PCS quantity must be greater than zero.';
                                        });
                                        return;
                                      }
                                      if (netWtVal <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Net Weight (kg) must be greater than zero.';
                                        });
                                        return;
                                      }
                                      inputs.add(
                                        OutwardLineInput(
                                          itemId: itemId,
                                          description: l.descCtrl.text.trim(),
                                          mode: StockMode.pcs,
                                          qty: pcsVal,
                                          pcsQty: pcsVal,
                                          netWeight: netWtVal,
                                          grossWeight:
                                              (rawGross != null && rawGross > 0)
                                                  ? rawGross
                                                  : null,
                                          ctnCount:
                                              (rawCtn != null && rawCtn > 0)
                                                  ? rawCtn
                                                  : null,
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
