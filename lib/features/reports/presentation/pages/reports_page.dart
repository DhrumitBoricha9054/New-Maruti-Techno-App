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
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';

/// Reports & Statement PDF viewer (`/api/reports/*` and `/api/reports/pdf/*`).
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _monthCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  int? _customerId;
  int? _supplierId;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<ReportsBloc>().state;
    _monthCtrl.text = state.month;
    _fromCtrl.text = state.from;
    _toCtrl.text = state.to;
    _searchCtrl.text = state.search;
    _customerId = state.customerId;
    _supplierId = state.supplierId;
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _monthCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadPdf(ReportsState state) async {
    setState(() => _downloading = true);
    final isStatement = state.type == ReportType.statement;
    final isMatrixDetail =
        state.type == ReportType.matrix && (_customerId ?? 0) > 0;
    final path = isMatrixDetail
        ? '/api/reports/matrix/customer/$_customerId/pdf'
        : isStatement
            ? '/api/reports/pdf/statement'
            : '/api/reports/pdf/summary';
    final query = <String, dynamic>{
      if (!isStatement && !isMatrixDetail) 'type': state.type.apiValue,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_customerId != null && !isMatrixDetail) 'customerId': _customerId,
      if (_supplierId != null && !isMatrixDetail) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty && !isMatrixDetail)
        'search': _searchCtrl.text.trim(),
    };

    final res = await sl<PdfDownloadService>().openRemotePdf(
      path: path,
      fileName: isMatrixDetail
          ? 'matrix-customer-$_customerId.pdf'
          : isStatement
              ? 'statement-${_monthCtrl.text.trim().isEmpty ? 'report' : _monthCtrl.text.trim()}.pdf'
              : 'summary-${state.type.apiValue}.pdf',
      queryParameters: query,
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'PDF Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _exportMatrixCsv() async {
    if ((_customerId ?? 0) <= 0) return;
    setState(() => _downloading = true);
    final query = <String, dynamic>{
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
    };
    final res = await sl<PdfDownloadService>().openRemoteFile(
      path: '/api/reports/matrix/customer/$_customerId/csv',
      fileName: 'matrix-customer-$_customerId.csv',
      defaultExtension: '.csv',
      queryParameters: query,
      share: true,
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'CSV Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _shareReportLink(ReportsState state) async {
    setState(() => _downloading = true);
    final isStatement = state.type == ReportType.statement;
    final isMatrixDetail =
        state.type == ReportType.matrix && (_customerId ?? 0) > 0;
    final pdfType = isMatrixDetail
        ? 'matrix_customer'
        : isStatement
            ? 'statement'
            : 'summary';
    final extra = <String, dynamic>{
      if (!isStatement && !isMatrixDetail) 'type': state.type.apiValue,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_supplierId != null) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
    };
    final res = await sl<PdfDownloadService>().createAndSharePdfLink(
      pdfType: pdfType,
      customerId: _customerId,
      extra: extra,
      shareSubject: '${state.type.label} Report',
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'Share Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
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
          child: BlocBuilder<ReportsBloc, ReportsState>(
            builder: (context, state) {
              CustomerState? customerState;
              try {
                customerState = context.watch<CustomerBloc>().state;
              } catch (_) {}
              final customerParties =
                  customerState?.customerParties ?? const [];
              final supplierParties =
                  customerState?.supplierParties ?? const [];
              final showCustomerPicker =
                  state.type == ReportType.customers ||
                      state.type == ReportType.statement ||
                      state.type == ReportType.items ||
                      state.type == ReportType.matrix;
              final showSupplierPicker = state.type == ReportType.pi;
              final validCustomerId =
                  customerParties.any((c) => c.id == _customerId)
                      ? _customerId
                      : null;
              final validSupplierId =
                  supplierParties.any((c) => c.id == _supplierId)
                      ? _supplierId
                      : null;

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
                                'Reports & PDFs',
                                style: AppTypography.screenTitle,
                              ),
                              Text(
                                'Monthly, party, item, PI & statements',
                                style: AppTypography.appBarSubtitle,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Download PDF Report',
                          onPressed:
                              _downloading ? null : () => _downloadPdf(state),
                          icon: _downloading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const AppLucideIcon(
                                  LucideGlyph.download,
                                  size: 20,
                                  color: Colors.white,
                                ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: 500,
                        child: SegmentedFilterBar<ReportType>(
                          selected: state.type,
                          onSelected: (t) => context
                              .read<ReportsBloc>()
                              .add(ReportTypeChanged(t)),
                          items: ReportType.values
                              .map(
                                (t) => FilterSegmentItem(
                                  value: t,
                                  label: t.label,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: WarehouseDateField(
                                controller: _fromCtrl,
                                hintText: 'From date',
                                fillColor: AppColors.surface,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: WarehouseDateField(
                                controller: _toCtrl,
                                hintText: 'To date',
                                fillColor: AppColors.surface,
                              ),
                            ),
                            const SizedBox(width: 8),
                            PrimaryActionButton(
                              expanded: false,
                              height: 44,
                              label: 'Apply',
                              onPressed: () {
                                context.read<ReportsBloc>().add(
                                      ReportFiltersUpdated(
                                        from: _fromCtrl.text.trim(),
                                        to: _toCtrl.text.trim(),
                                        month: _monthCtrl.text.trim(),
                                        customerId: showCustomerPicker
                                            ? _customerId
                                            : null,
                                        supplierId: showSupplierPicker
                                            ? _supplierId
                                            : null,
                                        search: _searchCtrl.text.trim(),
                                      ),
                                    );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (state.type == ReportType.statement) ...[
                              SizedBox(
                                width: 120,
                                child: TextField(
                                  controller: _monthCtrl,
                                  style: AppTypography.searchInput.copyWith(
                                    fontSize: 12.5,
                                  ),
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    isDense: true,
                                    hintText: 'YYYY-MM',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (showCustomerPicker)
                              Expanded(
                                child: DropdownButtonFormField<int?>(
                                  initialValue: validCustomerId,
                                  isExpanded: true,
                                  style: AppTypography.searchInput.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    hintText: 'All Customer Parties',
                                  ),
                                  items: [
                                    DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text(
                                        'All Customer Parties',
                                        style: AppTypography.meta,
                                      ),
                                    ),
                                    ...customerParties.map(
                                      (c) => DropdownMenuItem<int?>(
                                        value: c.id,
                                        child: Text(
                                          c.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) =>
                                      setState(() => _customerId = val),
                                ),
                              )
                            else if (showSupplierPicker)
                              Expanded(
                                child: DropdownButtonFormField<int?>(
                                  initialValue: validSupplierId,
                                  isExpanded: true,
                                  style: AppTypography.searchInput.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    hintText: 'All Supplier Parties',
                                  ),
                                  items: [
                                    DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text(
                                        'All Supplier Parties',
                                        style: AppTypography.meta,
                                      ),
                                    ),
                                    ...supplierParties.map(
                                      (c) => DropdownMenuItem<int?>(
                                        value: c.id,
                                        child: Text(
                                          c.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) =>
                                      setState(() => _supplierId = val),
                                ),
                              ),
                            if (!showSupplierPicker &&
                                state.type != ReportType.statement) ...[
                              if (showCustomerPicker) const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  style: AppTypography.searchInput.copyWith(
                                    fontSize: 12.5,
                                  ),
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    isDense: true,
                                    hintText: 'Search party, item or month',
                                  ),
                                ),
                              ),
                            ] else if (showSupplierPicker) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  style: AppTypography.searchInput.copyWith(
                                    fontSize: 12.5,
                                  ),
                                  decoration: const InputDecoration(
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    isDense: true,
                                    hintText: 'Search supplier',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async => context
                          .read<ReportsBloc>()
                          .add(const ReportsLoaded()),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          4,
                          AppSpacing.lg,
                          24,
                        ),
                        children: [
                          if (state.type == ReportType.matrix &&
                              (_customerId ?? 0) > 0) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: PrimaryActionButton(
                                    label: 'Matrix PDF',
                                    icon: LucideGlyph.fileText,
                                    isLoading: _downloading,
                                    onPressed: () => _downloadPdf(state),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SecondaryActionButton(
                                    label: 'CSV',
                                    icon: LucideGlyph.download,
                                    onPressed: _downloading
                                        ? null
                                        : _exportMatrixCsv,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SecondaryActionButton(
                                    label: 'Share Link',
                                    icon: LucideGlyph.share2,
                                    onPressed: _downloading
                                        ? null
                                        : () => _shareReportLink(state),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: ActionChip(
                                label: const Text('All Matrix Customers'),
                                avatar: const AppLucideIcon(
                                  LucideGlyph.chevronLeft,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                onPressed: () {
                                  setState(() => _customerId = null);
                                  context.read<ReportsBloc>().add(
                                        ReportFiltersUpdated(
                                          from: _fromCtrl.text.trim(),
                                          to: _toCtrl.text.trim(),
                                          month: _monthCtrl.text.trim(),
                                          customerId: null,
                                          supplierId: showSupplierPicker
                                              ? _supplierId
                                              : null,
                                          search: _searchCtrl.text.trim(),
                                        ),
                                      );
                                },
                              ),
                            ),
                          ] else if (state.type != ReportType.matrix)
                            Row(
                              children: [
                                Expanded(
                                  child: PrimaryActionButton(
                                    label: state.type == ReportType.statement
                                        ? 'Download Statement PDF'
                                        : 'Download ${state.type.label} Summary PDF',
                                    icon: LucideGlyph.fileText,
                                    isLoading: _downloading,
                                    onPressed: () => _downloadPdf(state),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 0,
                                  child: SecondaryActionButton(
                                    expanded: false,
                                    label: 'Share',
                                    icon: LucideGlyph.share2,
                                    onPressed: _downloading
                                        ? null
                                        : () => _shareReportLink(state),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),
                          if (state.payload.totals.isNotEmpty) ...[
                            WarehouseCard(
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                children: state.payload.totals.entries
                                    .map(
                                      (e) => StatusPill(
                                        label: '${e.key}: ${e.value}',
                                        tone: StatusTone.info,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (state.loading)
                            const WarehouseListSkeleton(showActionButton: false)
                          else if (state.errorMessage != null)
                            WarehouseErrorCard(
                              title: 'Could not load report',
                              subtitle: state.errorMessage!,
                              onRetry: () => context
                                  .read<ReportsBloc>()
                                  .add(const ReportsLoaded()),
                            )
                          else if (state.type == ReportType.statement) ...[
                            _StatementListCard(
                              title:
                                  'Inward Entries (${state.payload.inwardEntries.length})',
                              entries: state.payload.inwardEntries,
                            ),
                            const SizedBox(height: 12),
                            _StatementListCard(
                              title:
                                  'Outward Entries (${state.payload.outwardEntries.length})',
                              entries: state.payload.outwardEntries,
                            ),
                          ] else if (state.payload.rows.isEmpty)
                            WarehouseEmptyCard(
                              title: 'No report records',
                              subtitle: state.type == ReportType.matrix
                                  ? 'Select a customer or adjust dates to view the matrix.'
                                  : 'Try adjusting filters or dates.',
                            )
                          else ...[
                            if (state.type != ReportType.matrix) ...[
                              _ReportVisualChartCard(
                                type: state.type,
                                rows: state.payload.rows,
                              ),
                              const SizedBox(height: 12),
                            ],
                            ...state.payload.rows.map((row) {
                              final rowCustomerId = int.tryParse(
                                (row['customerId'] ?? row['id'] ?? '')
                                    .toString(),
                              );
                              final canTapMatrixCustomer =
                                  state.type == ReportType.matrix &&
                                      (_customerId ?? 0) <= 0 &&
                                      rowCustomerId != null &&
                                      rowCustomerId > 0;
                              final title = (row['name'] ??
                                      row['customerName'] ??
                                      row['supplierName'] ??
                                      row['itemName'] ??
                                      row['date'] ??
                                      row['entryDate'] ??
                                      row['month'] ??
                                      'Row')
                                  .toString();
                              final subtitle = row.entries
                                  .where((e) =>
                                      e.key != 'name' &&
                                      e.key != 'customerName' &&
                                      e.key != 'supplierName' &&
                                      e.key != 'itemName' &&
                                      e.key != 'date' &&
                                      e.key != 'entryDate' &&
                                      e.key != 'month' &&
                                      e.value != null)
                                  .map((e) => '${e.key}: ${e.value}')
                                  .join(' · ');

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: canTapMatrixCustomer
                                      ? () {
                                          setState(
                                            () => _customerId = rowCustomerId,
                                          );
                                          context.read<ReportsBloc>().add(
                                                ReportFiltersUpdated(
                                                  from: _fromCtrl.text.trim(),
                                                  to: _toCtrl.text.trim(),
                                                  month:
                                                      _monthCtrl.text.trim(),
                                                  customerId: rowCustomerId,
                                                  search:
                                                      _searchCtrl.text.trim(),
                                                ),
                                              );
                                        }
                                      : null,
                                  child: WarehouseCard(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                title,
                                                style: AppTypography.cardTitle,
                                              ),
                                              if (subtitle.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  subtitle,
                                                  style: AppTypography.meta,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        if (canTapMatrixCustomer)
                                          const AppLucideIcon(
                                            LucideGlyph.chevronRight,
                                            size: 16,
                                            color: AppColors.primary,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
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
    );
  }
}

class _ReportVisualChartCard extends StatelessWidget {
  const _ReportVisualChartCard({
    required this.type,
    required this.rows,
  });

  final ReportType type;
  final List<Map<String, dynamic>> rows;

  double _numVal(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final topRows = rows.take(6).toList();
    if (topRows.isEmpty) return const SizedBox.shrink();

    final isPi = type == ReportType.pi;
    final parsed = topRows.map((row) {
      final label = (row['month'] ??
              row['customerName'] ??
              row['supplierName'] ??
              row['itemName'] ??
              row['name'] ??
              'Row')
          .toString();
      if (isPi) {
        final sub = _numVal(row['subtotal'] ?? row['grandTotal']);
        final gst = _numVal(row['gstAmount'] ?? row['gstTotal']);
        return (label: label, a: sub, b: gst);
      }
      final a = _numVal(
        row['inwardKg'] ??
            row['inwardNetKg'] ??
            row['inwardPcs'] ??
            row['inwardQty'],
      );
      final b = _numVal(
        row['outwardKg'] ??
            row['outwardNetKg'] ??
            row['outwardPcs'] ??
            row['outwardQty'],
      );
      return (label: label, a: a, b: b);
    }).toList();

    final maxVal = parsed
        .map((e) => e.a > e.b ? e.a : e.b)
        .fold<double>(1.0, (prev, v) => v > prev ? v : prev);

    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${type.label} Comparison',
                  style: AppTypography.sectionTitle,
                ),
              ),
              Text(
                'Top ${parsed.length}',
                style: AppTypography.meta,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: parsed.map((e) {
              final hA = ((e.a / maxVal) * 76).clamp(4.0, 76.0);
              final hB = ((e.b / maxVal) * 76).clamp(4.0, 76.0);
              final shortLabel =
                  e.label.length > 7 ? '${e.label.substring(0, 6)}…' : e.label;

              return Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: 80,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 10,
                            height: hA,
                            decoration: BoxDecoration(
                              color: isPi
                                  ? AppColors.info
                                  : AppColors.chartInward,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 10,
                            height: hB,
                            decoration: BoxDecoration(
                              color: isPi
                                  ? AppColors.accentOrange
                                  : AppColors.chartOutward,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.badge.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPi ? AppColors.info : AppColors.chartInward,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(isPi ? 'Subtotal' : 'Inward', style: AppTypography.meta),
              const SizedBox(width: 14),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPi ? AppColors.accentOrange : AppColors.chartOutward,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(isPi ? 'GST' : 'Outward', style: AppTypography.meta),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatementListCard extends StatelessWidget {
  const _StatementListCard({
    required this.title,
    required this.entries,
  });

  final String title;
  final List<Map<String, dynamic>> entries;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.sectionTitle),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            Text('No entries in selected period.', style: AppTypography.meta)
          else
            for (final row in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${row['inwardNo'] ?? row['outwardNo'] ?? ''} · ${row['customerName'] ?? ''}',
                      style: AppTypography.cardTitle.copyWith(fontSize: 12.5),
                    ),
                    Text(
                      '${row['entryDate'] ?? ''} · ${row['status'] ?? row['summary'] ?? ''}',
                      style: AppTypography.meta,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
