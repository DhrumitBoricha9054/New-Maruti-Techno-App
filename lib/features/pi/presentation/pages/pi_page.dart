import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_list_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';
import 'package:flutter_application_1/features/pi/presentation/bloc/pi_bloc.dart';

/// Purchase / PI screen (`/api/pi`) with GST toggle, unitFormat locking, and `/api/pi/:id/pdf`.
class PiPage extends StatefulWidget {
  const PiPage({
    super.key,
    this.onDataMutated,
  });

  final VoidCallback? onDataMutated;

  @override
  State<PiPage> createState() => _PiPageState();
}

class _PiPageState extends State<PiPage> {
  final _searchCtrl = TextEditingController();
  int? _downloadingPdfId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadPdf(PurchaseOrder order) async {
    setState(() => _downloadingPdfId = order.id);
    final res = await sl<PdfDownloadService>().openRemotePdf(
      path: '/api/pi/${order.id}/pdf',
      fileName: 'PI-${order.challanNo}.pdf',
    );
    if (!mounted) return;
    setState(() => _downloadingPdfId = null);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'PDF Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _sharePiLink(PurchaseOrder order) async {
    setState(() => _downloadingPdfId = order.id);
    final res = await sl<PdfDownloadService>().createAndSharePdfLink(
      pdfType: 'pi',
      piId: order.id,
      shareSubject: 'PI ${order.challanNo} (${order.supplierName})',
    );
    if (!mounted) return;
    setState(() => _downloadingPdfId = null);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'Share Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  void _openDetail(PurchaseOrder order) {
    final piBloc = context.read<PiBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: '${order.challanNo} · ${order.supplierName}',
                subtitle:
                    'Date: ${order.entryDate}${order.note.isNotEmpty ? ' · ${order.note}' : ''}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Share WhatsApp PDF Link',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _sharePiLink(order);
                      },
                      icon: const AppLucideIcon(
                        LucideGlyph.share2,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Download Purchase PDF',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _downloadPdf(order);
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
                  const SizedBox(height: 14),
                  Text('Items', style: AppTypography.fieldLabel),
                  const SizedBox(height: 8),
                  ...order.items.map(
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
                                Text(
                                  '${line.formattedQty} × ₹${line.rate.toStringAsFixed(2)}',
                                  style: AppTypography.meta,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${line.computedTotal.toStringAsFixed(2)}',
                            style: AppTypography.cardQuantity,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        if (order.gstEnabled) ...[
                          _TotalRow(
                            label: 'Subtotal',
                            value: '₹${order.subtotal.toStringAsFixed(2)}',
                          ),
                          const SizedBox(height: 4),
                          _TotalRow(
                            label: 'GST (${order.gstPercent.toStringAsFixed(order.gstPercent % 1 == 0 ? 0 : 1)}%)',
                            value: '₹${order.gstAmount.toStringAsFixed(2)}',
                          ),
                          const Divider(height: 14),
                        ],
                        _TotalRow(
                          label: 'Grand Total',
                          value: '₹${order.grandTotal.toStringAsFixed(2)}',
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'PDF',
                          icon: LucideGlyph.download,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _downloadPdf(order);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'Delete',
                          onPressed: () async {
                            Navigator.of(sheetContext).pop();
                            final ok = await showWarehouseConfirmDialog(
                              context,
                              title: 'Delete ${order.challanNo}?',
                              subtitle:
                                  'Deducts purchased stock from inventory (blocked if negative).',
                              confirmLabel: 'Delete',
                            );
                            if (ok && mounted) {
                              piBloc.add(PiDeleted(order.id));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: PrimaryActionButton(
                          label: 'Edit',
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            showPurchaseFormSheet(context, existing: order);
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
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          onPressed: () => showPurchaseFormSheet(context),
          icon: const AppLucideIcon(LucideGlyph.plus, size: 18, color: Colors.white),
          label: Text(
            'Add Purchase',
            style: AppTypography.button.copyWith(color: Colors.white),
          ),
        ),
        body: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: MultiBlocListener(
            listeners: [
              BlocListener<PiBloc, PiState>(
                listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
                listener: (context, state) {
                  if (state.bannerTitle != null) {
                    showWarehouseSuccessBanner(
                      context,
                      title: state.bannerTitle!,
                      subtitle: 'Purchase & Inventory synced',
                    );
                    widget.onDataMutated?.call();
                  }
                },
              ),
              BlocListener<PiBloc, PiState>(
                listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
                listener: (context, state) {
                  if (state.errorMessage != null) {
                    showWarehouseAlertBanner(
                      context,
                      title: 'Purchase Alert',
                      subtitle: state.errorMessage!,
                    );
                  }
                },
              ),
            ],
            child: BlocBuilder<PiBloc, PiState>(
              builder: (context, state) {
                final filtered = state.filteredOrders;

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
                                Text(
                                  'Purchase (PI)',
                                  style: AppTypography.screenTitle,
                                ),
                                Text(
                                  '${state.orders.length} supplier challans',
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
                          context.read<PiBloc>().add(const PiLoaded());
                        },
                        child: ListView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            12,
                            AppSpacing.lg,
                            96,
                          ),
                          children: [
                            WarehouseDatePartyFilterBar(
                              searchController: _searchCtrl,
                              searchHint: 'Search challan no, supplier or item',
                              onSearchChanged: (q) => context
                                  .read<PiBloc>()
                                  .add(PiSearchChanged(q)),
                              onSearchClear: () => context
                                  .read<PiBloc>()
                                  .add(const PiSearchChanged('')),
                              fromDate: state.fromDate,
                              toDate: state.toDate,
                              selectedPartyId: state.supplierId,
                              partyFilterLabel: 'All Supplier Parties',
                              parties: context
                                  .watch<CustomerBloc>()
                                  .state
                                  .supplierParties
                                  .map((c) => (id: c.id, name: c.name))
                                  .toList(),
                              onApplyFilters: (from, to, supplierId) {
                                context.read<PiBloc>().add(
                                      PiDatePartyFilterUpdated(
                                        fromDate: from,
                                        toDate: to,
                                        supplierId: supplierId,
                                      ),
                                    );
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (state.status == PiLoadStatus.loading &&
                                state.orders.isEmpty)
                              const WarehouseListSkeleton(
                                showActionButton: false,
                              )
                            else if (state.status == PiLoadStatus.failure)
                              WarehouseErrorCard(
                                title: 'Could not load purchases',
                                subtitle:
                                    state.errorMessage ?? 'Check connection.',
                                onRetry: () =>
                                    context.read<PiBloc>().add(const PiLoaded()),
                              )
                            else if (filtered.isEmpty)
                              WarehouseEmptyCard(
                                title: 'No purchases found',
                                subtitle: 'Tap Add Purchase to create a PI.',
                                actionLabel: 'Reload',
                                onAction: () =>
                                    context.read<PiBloc>().add(const PiLoaded()),
                              )
                            else
                              ...filtered.map(
                                (order) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: WarehouseCard(
                                    onTap: () => _openDetail(order),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: const BoxDecoration(
                                            color: AppColors.warningTint,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: const AppLucideIcon(
                                            LucideGlyph.receipt,
                                            size: 20,
                                            color: AppColors.warning,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                order.supplierName,
                                                style: AppTypography.cardTitle,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${order.challanNo} · ${order.entryDate}',
                                                style: AppTypography.recordId,
                                              ),
                                              if (order.items.isNotEmpty)
                                                Text(
                                                  order.items
                                                      .map((l) =>
                                                          '${l.itemName}: ${l.formattedQty}')
                                                      .join(' · '),
                                                  style: AppTypography.meta,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Download Purchase PDF',
                                          onPressed: _downloadingPdfId == order.id
                                              ? null
                                              : () => _downloadPdf(order),
                                          icon: _downloadingPdfId == order.id
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '₹${order.grandTotal.toStringAsFixed(2)}',
                                              style: AppTypography.cardQuantity
                                                  .copyWith(fontSize: 14),
                                            ),
                                            const SizedBox(height: 4),
                                            StatusPill(
                                              label: order.gstEnabled
                                                  ? 'GST ${order.gstPercent.toStringAsFixed(0)}%'
                                                  : 'Total',
                                              tone: order.gstEnabled
                                                  ? StatusTone.info
                                                  : StatusTone.neutral,
                                            ),
                                          ],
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

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? AppTypography.cardTitle.copyWith(fontWeight: FontWeight.w700)
        : AppTypography.meta;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style.copyWith(color: AppColors.textPrimary)),
      ],
    );
  }
}

class _EditablePiLine {
  _EditablePiLine({
    this.itemId,
    String qtyText = '',
    String rateText = '',
  })  : qtyCtrl = TextEditingController(text: qtyText),
        rateCtrl = TextEditingController(text: rateText);

  int? itemId;
  final TextEditingController qtyCtrl;
  final TextEditingController rateCtrl;

  void dispose() {
    qtyCtrl.dispose();
    rateCtrl.dispose();
  }
}

Future<void> showPurchaseFormSheet(
  BuildContext context, {
  PurchaseOrder? existing,
}) async {
  final piBloc = context.read<PiBloc>();
  final customerBloc = context.read<CustomerBloc>();
  final catalogBloc = context.read<CatalogBloc>();
  if (customerBloc.state.customers.isEmpty) {
    customerBloc.add(const CustomersLoaded());
  }
  if (catalogBloc.state.items.isEmpty) {
    catalogBloc.add(const CatalogItemsLoaded());
  }

  final now = DateTime.now();
  final today =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  final challanCtrl = TextEditingController(text: existing?.challanNo ?? '');
  final dateCtrl = TextEditingController(text: existing?.entryDate ?? today);
  final noteCtrl = TextEditingController(text: existing?.note ?? '');
  bool gstEnabled = existing?.gstEnabled ?? false;
  double gstPercent = existing != null && existing.gstPercent > 0
      ? existing.gstPercent
      : 18.0;
  final gstPercentCtrl = TextEditingController(
    text: gstPercent.toStringAsFixed(gstPercent % 1 == 0 ? 0 : 1),
  );
  int? selectedSupplierId = existing?.supplierId;
  String? validationError;

  final lines = <_EditablePiLine>[
    if (existing != null)
      ...existing.items.map(
        (l) => _EditablePiLine(
          itemId: l.itemId,
          qtyText: l.qty.toString(),
          rateText: l.rate.toStringAsFixed(2),
        ),
      )
    else
      _EditablePiLine(),
  ];

  final fieldStyle = AppTypography.searchInput.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  const compactPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);

  final initialChallan = challanCtrl.text;
  final initialDate = dateCtrl.text;
  final initialNote = noteCtrl.text;
  final initialGstEnabled = gstEnabled;
  final initialGstPercent = gstPercent;
  final initialSupplierId = selectedSupplierId;
  final initialLineCount = lines.length;
  final initialLineSnapshots = lines
      .map((l) => '${l.itemId}:${l.qtyCtrl.text}:${l.rateCtrl.text}')
      .toList();

  bool hasUnsavedPiChanges() {
    if (challanCtrl.text != initialChallan ||
        dateCtrl.text != initialDate ||
        noteCtrl.text != initialNote ||
        gstEnabled != initialGstEnabled ||
        gstPercent != initialGstPercent ||
        selectedSupplierId != initialSupplierId ||
        lines.length != initialLineCount) {
      return true;
    }
    for (var i = 0; i < lines.length; i++) {
      final snap =
          '${lines[i].itemId}:${lines[i].qtyCtrl.text}:${lines[i].rateCtrl.text}';
      if (snap != initialLineSnapshots[i]) return true;
    }
    return false;
  }

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: hasUnsavedPiChanges,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          final supplierParties = customerBloc.state.supplierParties;
          final allSupplierItems = catalogBloc.state.items
              .where((it) => it.itemType == ItemType.supplier)
              .toList();

          final selectedSupplier =
              supplierParties.cast<Customer?>().firstWhere(
                    (s) => s?.id == selectedSupplierId,
                    orElse: () => null,
                  );

          // Per spec: if supplier has assigned items -> only those;
          // if supplier has 0 assigned items -> all supplier items allowed.
          final availableItems = (selectedSupplier != null &&
                  selectedSupplier.items.isNotEmpty)
              ? selectedSupplier.items
              : allSupplierItems;

          double subtotal = 0;
          for (final l in lines) {
            final q = double.tryParse(l.qtyCtrl.text.trim()) ?? 0;
            final r = double.tryParse(l.rateCtrl.text.trim()) ?? 0;
            subtotal += q * r;
          }
          final effectiveGst = gstEnabled ? (subtotal * gstPercent / 100) : 0.0;
          final grandTotal = subtotal + effectiveGst;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WarehouseSheetHeader(
                  title: existing == null
                      ? 'Create Purchase (PI)'
                      : 'Edit ${existing.challanNo}',
                  onClose: () => Navigator.of(sheetContext).maybePop(),
                ),
                const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: TextField(
                              controller: challanCtrl,
                              style: fieldStyle,
                              decoration: const InputDecoration(
                                filled: true,
                                fillColor: AppColors.background,
                                isDense: true,
                                contentPadding: compactPadding,
                                hintText: 'Challan No *',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 5,
                            child: WarehouseDateField(controller: dateCtrl),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        initialValue: selectedSupplier?.id,
                        isExpanded: true,
                        style: fieldStyle,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          contentPadding: compactPadding,
                          hintText: 'Select Supplier Party',
                        ),
                        items: supplierParties
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(
                                  s.name,
                                  style: fieldStyle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (sid) {
                          setModalState(() {
                            selectedSupplierId = sid;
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
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Spec UI fix: Items (N) left, + Add Row right
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Items (${lines.length})',
                            style: AppTypography.fieldLabel,
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(
                                () => lines.add(_EditablePiLine()),
                              );
                            },
                            child: Text(
                              '+ Add Row',
                              style: AppTypography.button.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      ...List.generate(lines.length, (i) {
                        final line = lines[i];
                        final validId = availableItems
                                .any((it) => it.id == line.itemId)
                            ? line.itemId
                            : null;
                        final pickedItem = availableItems
                            .cast<CatalogItem?>()
                            .firstWhere(
                              (it) => it?.id == validId,
                              orElse: () => null,
                            );
                        final lockedUnit = pickedItem?.unitFormat ?? 'PCS';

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
                                      initialValue: validId,
                                      isExpanded: true,
                                      style: fieldStyle,
                                      decoration: const InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        isDense: true,
                                        contentPadding: compactPadding,
                                        hintText: 'Select supplier item',
                                      ),
                                      items: availableItems
                                          .map(
                                            (it) => DropdownMenuItem(
                                              value: it.id,
                                              child: Text(
                                                '${it.name} (${it.unitFormat})',
                                                style: fieldStyle,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) => setModalState(() {
                                        line.itemId = val;
                                        validationError = null;
                                      }),
                                    ),
                                  ),
                                  if (lines.length > 1)
                                    IconButton(
                                      onPressed: () => setModalState(() {
                                        lines.removeAt(i).dispose();
                                      }),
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      lockedUnit,
                                      style: AppTypography.badge.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: line.qtyCtrl,
                                      style: fieldStyle,
                                      onChanged: (_) => setModalState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: const InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        isDense: true,
                                        contentPadding: compactPadding,
                                        hintText: 'Qty',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: line.rateCtrl,
                                      style: fieldStyle,
                                      onChanged: (_) => setModalState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: const InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        isDense: true,
                                        contentPadding: compactPadding,
                                        hintText: 'Rate (₹)',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Apply GST', style: AppTypography.fieldLabel),
                          Switch(
                            value: gstEnabled,
                            activeTrackColor: AppColors.primary,
                            onChanged: (val) =>
                                setModalState(() => gstEnabled = val),
                          ),
                        ],
                      ),
                      if (gstEnabled) ...[
                        Wrap(
                          spacing: 8,
                          children: [5.0, 12.0, 18.0, 28.0].map((pct) {
                            final selected = gstPercent == pct;
                            return ChoiceChip(
                              label: Text('${pct.toInt()}%'),
                              selected: selected,
                              selectedColor: AppColors.primaryTint,
                              onSelected: (_) {
                                setModalState(() {
                                  gstPercent = pct;
                                  gstPercentCtrl.text = pct.toInt().toString();
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: gstPercentCtrl,
                          style: fieldStyle,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (val) {
                            setModalState(() {
                              gstPercent = double.tryParse(val.trim()) ?? 0.0;
                            });
                          },
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            isDense: true,
                            contentPadding: compactPadding,
                            labelText: 'Custom GST %',
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            if (gstEnabled) ...[
                              _TotalRow(
                                label: 'Subtotal',
                                value: '₹${subtotal.toStringAsFixed(2)}',
                              ),
                              const SizedBox(height: 4),
                              _TotalRow(
                                label: 'GST (${gstPercent.toStringAsFixed(1)}%)',
                                value: '₹${effectiveGst.toStringAsFixed(2)}',
                              ),
                              const Divider(height: 12),
                            ],
                            _TotalRow(
                              label: 'Grand Total',
                              value: '₹${grandTotal.toStringAsFixed(2)}',
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                      if (validationError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          validationError!,
                          style: AppTypography.meta.copyWith(
                            color: AppColors.critical,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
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
                                  ? 'Save Purchase'
                                  : 'Update Purchase',
                              onPressed: () {
                                final challan = challanCtrl.text.trim();
                                if (challan.isEmpty) {
                                  setModalState(() {
                                    validationError = 'Challan No is required.';
                                  });
                                  return;
                                }
                                if (selectedSupplierId == null ||
                                    selectedSupplierId! <= 0) {
                                  setModalState(() {
                                    validationError =
                                        'Please select a supplier party.';
                                  });
                                  return;
                                }
                                final inputs = <PurchaseLineInput>[];
                                for (final l in lines) {
                                  final qty =
                                      double.tryParse(l.qtyCtrl.text.trim()) ??
                                          0;
                                  final rate =
                                      double.tryParse(l.rateCtrl.text.trim()) ??
                                          0;
                                  if ((l.itemId ?? 0) <= 0 || qty <= 0) {
                                    setModalState(() {
                                      validationError =
                                          'Select item and valid qty for each row.';
                                    });
                                    return;
                                  }
                                  inputs.add(
                                    PurchaseLineInput(
                                      itemId: l.itemId!,
                                      qty: qty,
                                      rate: rate,
                                    ),
                                  );
                                }
                                if (existing == null) {
                                  piBloc.add(
                                    PiCreated(
                                      challanNo: challan,
                                      entryDate: dateCtrl.text.trim(),
                                      supplierId: selectedSupplierId!,
                                      note: noteCtrl.text.trim(),
                                      gstEnabled: gstEnabled,
                                      gstPercent:
                                          gstEnabled ? gstPercent : 0.0,
                                      items: inputs,
                                    ),
                                  );
                                } else {
                                  piBloc.add(
                                    PiUpdated(
                                      id: existing.id,
                                      challanNo: challan,
                                      entryDate: dateCtrl.text.trim(),
                                      supplierId: selectedSupplierId!,
                                      note: noteCtrl.text.trim(),
                                      gstEnabled: gstEnabled,
                                      gstPercent:
                                          gstEnabled ? gstPercent : 0.0,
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
}
