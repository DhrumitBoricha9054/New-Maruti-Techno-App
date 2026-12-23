import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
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
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receipt.inwardNo,
                              style: AppTypography.recordId.copyWith(fontSize: 12),
                            ),
                            Text(
                              receipt.customerName,
                              style: AppTypography.sectionTitle,
                            ),
                            Text(
                              'Date: ${receipt.entryDate}${receipt.note.isNotEmpty ? ' · ${receipt.note}' : ''}',
                              style: AppTypography.meta,
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        label: _statusLabel(receipt.status),
                        tone: _statusTone(receipt.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Line Items', style: AppTypography.fieldLabel),
                  const SizedBox(height: 8),
                  ...receipt.items.map(
                    (line) => Container(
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
                                  'Used: ${line.mode.formatQty(line.usedQty)} ${line.mode.label} · Remaining: ${line.mode.formatQty(line.remainingQty)} ${line.mode.label}',
                                  style: AppTypography.meta,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${line.mode.formatQty(line.qty)} ${line.mode.label}',
                            style: AppTypography.cardQuantity,
                          ),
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
                              title: 'Delete ${receipt.inwardNo}?',
                              subtitle: receipt.hasDispatchedStock
                                  ? 'Some stock has been dispatched; server protects used lines.'
                                  : 'This inward entry will be removed.',
                              confirmLabel: 'Delete',
                            );
                            if (ok && mounted) {
                              context
                                  .read<InwardBloc>()
                                  .add(InwardReceiptDeleted(receipt.id));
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
                      WarehouseSearchBar(
                        controller: _searchController,
                        hintText: 'Search inward no, customer or note',
                        onChanged: (q) => context
                            .read<InwardBloc>()
                            .add(InwardSearchChanged(q)),
                        onClear: () => context
                            .read<InwardBloc>()
                            .add(const InwardSearchChanged('')),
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
                                      '${l.itemName}: ${l.mode.formatQty(l.remainingQty)}/${l.mode.formatQty(l.qty)} ${l.mode.label}')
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
    String description = '',
    this.lockedByOutward = false,
  })  : qtyCtrl = TextEditingController(text: qtyText),
        descCtrl = TextEditingController(text: description);

  final int? id;
  int? itemId;
  StockMode mode;
  final TextEditingController qtyCtrl;
  final TextEditingController descCtrl;
  final bool lockedByOutward;

  void dispose() {
    qtyCtrl.dispose();
    descCtrl.dispose();
  }
}

/// Create / Edit Inward Receipt modal enforcing customer-assigned items and PCS/KG rules.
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

  if (existing == null) {
    sl<GetNextInwardNumber>()(const NoParams()).then((res) {
      res.fold(
        onFailure: (_) {},
        onSuccess: (nextNo) {
          if (inwardNoCtrl.text.isEmpty) {
            inwardNoCtrl.text = nextNo;
          }
        },
      );
    });
  }

  int? selectedCustomerId = existing?.customerId;
  String? validationError;
  final lines = <_EditableInwardLine>[
    if (existing != null)
      ...existing.items.map(
        (l) => _EditableInwardLine(
          id: l.id,
          itemId: l.itemId,
          mode: l.mode,
          qtyText: l.mode.formatQty(l.qty),
          description: l.description,
          lockedByOutward: l.usedQty > 0,
        ),
      )
    else
      _EditableInwardLine(),
  ];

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
          return BlocBuilder<CustomerBloc, CustomerState>(
            bloc: customerBloc,
            builder: (modalContext, customerState) {
              final customers = customerState.customers;
              final selectedCustomer = customers.cast<Customer?>().firstWhere(
                    (c) => c?.id == selectedCustomerId,
                    orElse: () => null,
                  );
              final assignedItems =
                  selectedCustomer?.items ?? const <CatalogItem>[];
              final hasLockedLine = lines.any((l) => l.lockedByOutward);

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
                                ? 'Create Inward Entry'
                                : 'Edit ${existing.inwardNo}',
                            style: AppTypography.sectionTitle,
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
                                    hintText: 'Inward No (auto)',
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
                                'No items assigned to ${selectedCustomer.name}. Assign items in Customers first.',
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
                                                    it.name,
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
                                          onChanged: line.lockedByOutward
                                              ? null
                                              : (m) {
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
                                      ? 'Save Inward'
                                      : 'Update Inward',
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
                                            'Please select an entry date.';
                                      });
                                      return;
                                    }
                                    final inputs = lines
                                        .map(
                                          (l) => InwardLineInput(
                                            id: l.id,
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
                                              'Please select an assigned item for each line.';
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
                                      inwardBloc.add(
                                        InwardReceiptCreated(
                                          inwardNo: inwardNoCtrl.text.trim(),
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
                                          inwardNo: inwardNoCtrl.text.trim(),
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
