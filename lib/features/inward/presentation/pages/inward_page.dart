import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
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
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';

class InwardPage extends StatefulWidget {
  const InwardPage({
    super.key,
    required this.hubName,
    required this.onDataMutated,
  });

  final String hubName;
  final VoidCallback onDataMutated;

  @override
  State<InwardPage> createState() => _InwardPageState();
}

class _InwardPageState extends State<InwardPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetail(InwardReceipt receipt) {
    final inwardBloc = context.read<InwardBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: '${receipt.inwardNo} · ${receipt.customerName}',
                subtitle:
                    'Date: ${receipt.entryDate}${receipt.note.isNotEmpty ? ' · ${receipt.note}' : ''}',
                trailing: StatusPill(
                  label: _statusLabel(receipt.status),
                  tone: _statusTone(receipt.status),
                ),
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
                  const SizedBox(height: 16),
                  Text('Line Items', style: AppTypography.fieldLabel),
                  const SizedBox(height: 8),
                  ...receipt.items.map((line) {
                    final extras = <String>[
                      if (line.netWeight != null)
                        'Net ${line.netWeight!.toStringAsFixed(3)}kg',
                      if (line.grossWeight != null)
                        'Gross ${line.grossWeight!.toStringAsFixed(3)}kg',
                      if (line.ctnCount != null)
                        'CTN ${StockModeX.formatDecimal(line.ctnCount!)}',
                    ];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.itemName,
                                  style: AppTypography.cardTitle,
                                ),
                                if (line.description.isNotEmpty)
                                  Text(
                                    line.description,
                                    style: AppTypography.meta,
                                  ),
                                Text(
                                  'Remaining: ${line.formattedRemaining}',
                                  style: AppTypography.meta,
                                ),
                                if (extras.isNotEmpty)
                                  Text(
                                    extras.join(' · '),
                                    style: AppTypography.meta,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            line.formattedTotal,
                            style: AppTypography.cardQuantity.copyWith(
                              fontSize: line.mode == StockMode.both ? 12.5 : 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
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
                              title: 'Delete ${receipt.inwardNo}?',
                              subtitle: receipt.hasDispatchedStock
                                  ? 'Some stock has been dispatched; server protects used lines.'
                                  : 'This inward entry will be removed.',
                              confirmLabel: 'Delete',
                            );
                            if (ok && mounted) {
                              inwardBloc.add(InwardReceiptDeleted(receipt.id));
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
                            showReceiveReceiptSheet(context, existing: receipt);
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
        BlocListener<InwardBloc, InwardState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Inward stock synced',
              );
              widget.onDataMutated();
            }
          },
        ),
        BlocListener<InwardBloc, InwardState>(
          listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showWarehouseAlertBanner(
                context,
                title: 'Inward Alert',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<InwardBloc, InwardState>(
        builder: (context, state) {
          final filtered = state.filteredReceipts;

          return Column(
            children: [
              WarehouseTabHeader(
                title: 'Inward receipts',
                subtitle:
                    '${state.pendingCount} pending · ${state.partialCount} partial · ${widget.hubName}',
                onLogoTap: () =>
                    context.read<InwardBloc>().add(const InwardReceiptsLoaded()),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    context
                        .read<InwardBloc>()
                        .add(const InwardReceiptsLoaded());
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
                        searchHint: 'Search inward no, party or note',
                        onSearchChanged: (q) => context
                            .read<InwardBloc>()
                            .add(InwardSearchChanged(q)),
                        onSearchClear: () => context
                            .read<InwardBloc>()
                            .add(const InwardSearchChanged('')),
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
                          context.read<InwardBloc>().add(
                                InwardDatePartyFilterUpdated(
                                  fromDate: from,
                                  toDate: to,
                                  customerId: customerId,
                                ),
                              );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedFilterBar<InwardFilter>(
                        selected: state.filter,
                        onSelected: (f) => context
                            .read<InwardBloc>()
                            .add(InwardFilterChanged(f)),
                        items: [
                          FilterSegmentItem(
                            value: InwardFilter.all,
                            label: 'All ${state.receipts.length}',
                          ),
                          FilterSegmentItem(
                            value: InwardFilter.pending,
                            label: 'Pending ${state.pendingCount}',
                          ),
                          FilterSegmentItem(
                            value: InwardFilter.partial,
                            label: 'Partial ${state.partialCount}',
                          ),
                          FilterSegmentItem(
                            value: InwardFilter.completed,
                            label: 'Done ${state.completedCount}',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.status == InwardLoadStatus.loading &&
                          state.receipts.isEmpty)
                        const WarehouseListSkeleton(showActionButton: false)
                      else if (state.status == InwardLoadStatus.failure)
                        WarehouseErrorCard(
                          title: 'Could not load inward entries',
                          subtitle:
                              state.errorMessage ?? 'Check your connection.',
                          onRetry: () => context
                              .read<InwardBloc>()
                              .add(const InwardReceiptsLoaded()),
                        )
                      else if (filtered.isEmpty)
                        WarehouseEmptyCard(
                          title: 'No inward entries found',
                          subtitle: 'Try another search or filter.',
                          actionLabel: 'Clear search',
                          onAction: () {
                            _searchController.clear();
                            context.read<InwardBloc>()
                              ..add(const InwardSearchChanged(''))
                              ..add(
                                  const InwardFilterChanged(InwardFilter.all));
                          },
                        )
                      else
                        ...filtered.map((receipt) {
                          final tint = _statusTint(receipt.status);
                          final color = _statusColor(receipt.status);
                          final summaryLine = receipt.items.isEmpty
                              ? receipt.note
                              : receipt.items
                                  .map((l) =>
                                      '${l.itemName}: ${l.formattedRemaining} / ${l.formattedTotal}')
                                  .join(' · ');

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WarehouseCard(
                              onTap: () => _openDetail(receipt),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: tint,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: AppLucideIcon(
                                      LucideGlyph.package,
                                      size: 20,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          receipt.customerName,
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
                                          '${receipt.inwardNo} · ${receipt.entryDate}',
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
                                        '${receipt.items.length} line${receipt.items.length == 1 ? '' : 's'}',
                                        style: AppTypography.cardTitle,
                                      ),
                                      const SizedBox(height: 6),
                                      StatusPill(
                                        label: _statusLabel(receipt.status),
                                        tone: _statusTone(receipt.status),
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

  static String _statusLabel(InwardStatus s) => switch (s) {
        InwardStatus.pending => 'Pending',
        InwardStatus.partial => 'Partial',
        InwardStatus.completed => 'Completed',
      };

  static StatusTone _statusTone(InwardStatus s) => switch (s) {
        InwardStatus.pending => StatusTone.warning,
        InwardStatus.partial => StatusTone.info,
        InwardStatus.completed => StatusTone.success,
      };

  static Color _statusTint(InwardStatus s) => switch (s) {
        InwardStatus.pending => AppColors.warningTint,
        InwardStatus.partial => AppColors.infoTint,
        InwardStatus.completed => AppColors.successTint,
      };

  static Color _statusColor(InwardStatus s) => switch (s) {
        InwardStatus.pending => AppColors.warning,
        InwardStatus.partial => AppColors.info,
        InwardStatus.completed => AppColors.success,
      };
}

class _EditableInwardLine {
  _EditableInwardLine({
    this.id,
    this.itemId,
    this.mode = StockMode.pcs,
    String qtyText = '',
    String pcsQtyText = '',
    String kgQtyText = '',
    String netWeightText = '',
    String grossWeightText = '',
    String ctnCountText = '',
    String description = '',
    this.lockedByOutward = false,
    this.pcsManuallyEdited = false,
  })  : qtyCtrl = TextEditingController(text: qtyText),
        pcsQtyCtrl = TextEditingController(text: pcsQtyText),
        kgQtyCtrl = TextEditingController(text: kgQtyText),
        netWtCtrl = TextEditingController(text: netWeightText),
        grossWtCtrl = TextEditingController(text: grossWeightText),
        ctnCtrl = TextEditingController(text: ctnCountText),
        descCtrl = TextEditingController(text: description);

  final int? id;
  int? itemId;
  StockMode mode;
  final TextEditingController qtyCtrl;
  final TextEditingController pcsQtyCtrl;
  final TextEditingController kgQtyCtrl;
  final TextEditingController netWtCtrl;
  final TextEditingController grossWtCtrl;
  final TextEditingController ctnCtrl;
  final TextEditingController descCtrl;
  final bool lockedByOutward;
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

/// Create / Edit Inward Receipt modal (manual required Inward No, PCS/KG/BOTH manual entry, weights/CTN).
Future<void> showReceiveReceiptSheet(
  BuildContext context, {
  InwardReceipt? existing,
}) async {
  final inwardBloc = context.read<InwardBloc>();
  final customerBloc = context.read<CustomerBloc>();
  if (customerBloc.state.customers.isEmpty) {
    customerBloc.add(const CustomersLoaded());
  }

  final now = DateTime.now();
  final today =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  final inwardNoCtrl = TextEditingController(text: existing?.inwardNo ?? '');
  final dateCtrl = TextEditingController(text: existing?.entryDate ?? today);
  final noteCtrl = TextEditingController(text: existing?.note ?? '');

  int? selectedCustomerId = existing?.customerId;
  String? validationError;
  final lines = <_EditableInwardLine>[
    if (existing != null)
      ...existing.items.map(
        (l) => _EditableInwardLine(
          id: l.id,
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
          lockedByOutward: l.usedQty > 0,
          pcsManuallyEdited: true,
        ),
      )
    else
      _EditableInwardLine(),
  ];

  void tryAutoCalcPcs(
    _EditableInwardLine line,
    List<CatalogItem> assignedItems,
  ) {
    if (line.pcsManuallyEdited || line.itemId == null) return;
    CatalogItem? pickedItem;
    for (final it in assignedItems) {
      if (it.id == line.itemId) {
        pickedItem = it;
        break;
      }
    }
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

  final fieldStyle = AppTypography.searchInput.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  const compactPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);

  final initialInwardNo = inwardNoCtrl.text;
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

  bool hasUnsavedInwardChanges() {
    if (inwardNoCtrl.text != initialInwardNo ||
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
    hasUnsavedChanges: hasUnsavedInwardChanges,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          return BlocBuilder<CustomerBloc, CustomerState>(
            bloc: customerBloc,
            builder: (modalContext, customerState) {
              // Strictly customer parties only per API rule.
              final customerParties = customerState.customerParties;
              final selectedCustomer =
                  customerParties.cast<Customer?>().firstWhere(
                        (c) => c?.id == selectedCustomerId,
                        orElse: () => null,
                      );
              final assignedItems =
                  selectedCustomer?.items ?? const <CatalogItem>[];
              final hasLockedLine = lines.any((l) => l.lockedByOutward);

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WarehouseSheetHeader(
                      title: existing == null
                          ? 'Create Inward Entry'
                          : 'Edit ${existing.inwardNo}',
                      onClose: () => Navigator.of(sheetContext).maybePop(),
                    ),
                    const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: TextField(
                                  controller: inwardNoCtrl,
                                  style: fieldStyle,
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.background,
                                    isDense: true,
                                    contentPadding: compactPadding,
                                    hintText: 'Inward No *',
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
                                      '${c.name} (${c.items.length} items)',
                                      style: fieldStyle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: hasLockedLine
                                ? null
                                : (cid) {
                                    setModalState(() {
                                      selectedCustomerId = cid;
                                      validationError = null;
                                      for (final l in lines) {
                                        l.itemId = null;
                                      }
                                    });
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
                              hintText: 'Note (optional)',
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
                                  'Items (Customer-assigned only)',
                                  style: AppTypography.fieldLabel,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setModalState(
                                    () => lines.add(_EditableInwardLine()),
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
                          if (selectedCustomer != null && assignedItems.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'No items assigned to ${selectedCustomer.name}. Assign items in Parties first.',
                                style: AppTypography.meta
                                    .copyWith(color: AppColors.critical),
                              ),
                            ),
                          ...List.generate(lines.length, (i) {
                            final line = lines[i];
                            final validItemId = assignedItems
                                    .any((it) => it.id == line.itemId)
                                ? line.itemId
                                : null;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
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
                                            hintText: 'Select assigned item',
                                            hintStyle: TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                          items: assignedItems
                                              .map(
                                                (it) => DropdownMenuItem(
                                                  value: it.id,
                                                  child: Text(
                                                    it.weight > 0
                                                        ? '${it.name} (${it.weight.toStringAsFixed(3)} gm/pc)'
                                                        : it.name,
                                                    style: fieldStyle,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: line.lockedByOutward
                                              ? null
                                              : (val) => setModalState(() {
                                                    line.itemId = val;
                                                    validationError = null;
                                                    tryAutoCalcPcs(
                                                      line,
                                                      assignedItems,
                                                    );
                                                  }),
                                        ),
                                      ),
                                      if (lines.length > 1 &&
                                          !line.lockedByOutward)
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
                                          onChanged: line.lockedByOutward
                                              ? null
                                              : (m) {
                                                  if (m != null) {
                                                    setModalState(() {
                                                      line.mode = m;
                                                      validationError = null;
                                                      tryAutoCalcPcs(
                                                        line,
                                                        assignedItems,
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
                                            assignedItems,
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
                                      ? 'Save Inward'
                                      : 'Update Inward',
                                  onPressed: () {
                                    final inwardNo = inwardNoCtrl.text.trim();
                                    if (inwardNo.isEmpty) {
                                      setModalState(() {
                                        validationError =
                                            'Inward No is required.';
                                      });
                                      return;
                                    }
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
                                            'Please select an entry date.';
                                      });
                                      return;
                                    }

                                    final inputs = <InwardLineInput>[];
                                    for (final l in lines) {
                                      final itemId = l.itemId ?? 0;
                                      if (itemId <= 0) {
                                        setModalState(() {
                                          validationError =
                                              'Please select an assigned item for each line.';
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
                                        InwardLineInput(
                                          id: l.id,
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
                                      inwardBloc.add(
                                        InwardReceiptCreated(
                                          inwardNo: inwardNo,
                                          entryDate: dateCtrl.text.trim(),
                                          customerId: selectedCustomerId!,
                                          note: noteCtrl.text.trim(),
                                          items: inputs,
                                        ),
                                      );
                                    } else {
                                      inwardBloc.add(
                                        InwardReceiptUpdated(
                                          id: existing.id,
                                          inwardNo: inwardNo,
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
