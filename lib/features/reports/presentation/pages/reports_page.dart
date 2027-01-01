import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/usecases/manage_customers.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/pi/domain/usecases/manage_purchase_orders.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:flutter_application_1/features/reports/presentation/utils/report_csv_exporter.dart';

/// Reports & Statement PDF viewer (`/api/reports/*` and `/api/reports/pdf/*`).
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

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
  bool _csvTabActive = false;
  bool _filtersExpanded = false;
  String _selectedYear = 'all';
  String _balanceStatus = 'all';
  String? _exportingRawKind;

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
    final isMatrix = state.type == ReportType.matrix;
    final isMatrixDetail = isMatrix && (_customerId ?? 0) > 0;
    final isMatrixAll = isMatrix && !isMatrixDetail;
    final path = isMatrixDetail
        ? '/api/reports/pdf/matrix/customer/$_customerId'
        : isMatrixAll
            ? '/api/reports/pdf/matrix/customers'
            : isStatement
                ? '/api/reports/pdf/statement'
                : '/api/reports/pdf/summary';
    final query = <String, dynamic>{
      if (!isStatement && !isMatrix) 'type': state.type.apiValue,
      if (isMatrix) 'mode': state.mode,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_customerId != null && !isMatrixDetail) 'customerId': _customerId,
      if (_supplierId != null && !isMatrix) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty && !isMatrix)
        'search': _searchCtrl.text.trim(),
    };

    final res = await sl<PdfDownloadService>().openRemotePdf(
      path: path,
      fileName: isMatrixDetail
          ? 'matrix-customer-$_customerId.pdf'
          : isMatrixAll
              ? 'matrix-customers.pdf'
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
      'mode': context.read<ReportsBloc>().state.mode,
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
    final isMatrix = state.type == ReportType.matrix;
    final isMatrixDetail = isMatrix && (_customerId ?? 0) > 0;
    final isMatrixAll = isMatrix && !isMatrixDetail;
    final pdfType = isMatrixDetail
        ? 'matrix_customer'
        : isMatrixAll
            ? 'matrix_customers'
            : isStatement
                ? 'statement'
                : 'summary';
    final extra = <String, dynamic>{
      if (!isStatement && !isMatrix) 'type': state.type.apiValue,
      if (isMatrix) 'mode': state.mode,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_supplierId != null && !isMatrix) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty && !isMatrix)
        'search': _searchCtrl.text.trim(),
    };
    final fallbackPath = isMatrixDetail
        ? '/api/reports/pdf/matrix/customer/$_customerId'
        : isMatrixAll
            ? '/api/reports/pdf/matrix/customers'
            : isStatement
                ? '/api/reports/pdf/statement'
                : '/api/reports/pdf/summary';
    final fallbackQuery = <String, dynamic>{
      if (!isStatement && !isMatrix) 'type': state.type.apiValue,
      if (isMatrix) 'mode': state.mode,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_customerId != null && !isMatrixDetail) 'customerId': _customerId,
      if (_supplierId != null && !isMatrix) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty && !isMatrix)
        'search': _searchCtrl.text.trim(),
    };
    final res = await sl<PdfDownloadService>().createAndSharePdfLink(
      pdfType: pdfType,
      customerId: _customerId,
      extra: extra,
      shareSubject: '${state.type.label} Report',
      fallbackPdfPath: fallbackPath,
      fallbackFileName: isMatrixDetail
          ? 'matrix-customer-$_customerId.pdf'
          : isStatement
              ? 'statement-${_monthCtrl.text.trim().isEmpty ? 'report' : _monthCtrl.text.trim()}.pdf'
              : 'summary-${state.type.apiValue}.pdf',
      fallbackQueryParameters: fallbackQuery,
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

  Future<void> _exportTabCsv(ReportsState state) async {
    if (state.type == ReportType.matrix && (_customerId ?? 0) > 0) {
      await _exportMatrixCsv();
      return;
    }
    setState(() => _downloading = true);
    final payloadRows = state.type == ReportType.statement
        ? [
            ...state.payload.inwardEntries
                .map((e) => <String, dynamic>{...e, 'type': 'Inward'}),
            ...state.payload.outwardEntries
                .map((e) => <String, dynamic>{...e, 'type': 'Outward'}),
          ]
        : state.payload.rows;
    final built = ReportCsvExporter.buildForTab(
      state.type,
      payloadRows,
      mode: state.mode,
    );
    final res = await ReportCsvExporter.exportAndShareCsv(
      fileName: '${state.type.apiValue}-report.csv',
      headers: built.headers,
      rows: built.rows,
      shareSubject: '${state.type.label} Report CSV',
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'CSV Export Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _downloadRowStatementPdf({
    String? month,
    int? customerId,
    required String fileName,
  }) async {
    setState(() => _downloading = true);
    final res = await sl<PdfDownloadService>().openRemotePdf(
      path: '/api/reports/pdf/statement',
      fileName: fileName,
      queryParameters: {
        if (month != null && month.isNotEmpty) 'month': month,
        if (customerId != null && customerId > 0) 'customerId': customerId,
        if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
        if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      },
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

  Future<void> _exportRawCsv(String kind) async {
    setState(() => _exportingRawKind = kind);
    try {
      late final List<String> headers;
      late final List<List<Object?>> rows;
      late final String fileName;

      switch (kind) {
        case 'inward':
          final res =
              await sl<GetInwardReceipts>()(const GetInwardReceiptsParams());
          final list = res.fold(
            onFailure: (f) => throw Exception(f.message),
            onSuccess: (v) => v,
          );
          headers = const [
            'Inward No',
            'Date',
            'Customer',
            'Status',
            'Item',
            'Mode',
            'Qty (PCS)',
            'Net Wt (kg)',
            'Gross Wt (kg)',
            'CTN',
          ];
          rows = [
            for (final r in list)
              for (final line in r.items)
                [
                  r.inwardNo,
                  formatDisplayDate(r.entryDate),
                  r.customerName,
                  r.status.name,
                  line.itemName,
                  line.mode.name,
                  line.pcsQty,
                  line.netWeight,
                  line.grossWeight ?? '',
                  line.ctnCount ?? '',
                ],
          ];
          fileName = 'inward-report.csv';
        case 'outward':
          final res = await sl<GetOutwardOrders>()();
          final list = res.fold(
            onFailure: (f) => throw Exception(f.message),
            onSuccess: (v) => v,
          );
          headers = const [
            'Outward No',
            'Date',
            'Customer',
            'Item',
            'Mode',
            'Qty (PCS)',
            'Net Wt (kg)',
            'Inward No (Linked)',
          ];
          rows = [
            for (final o in list)
              for (final line in o.items)
                [
                  o.outwardNo,
                  formatDisplayDate(o.entryDate),
                  o.customerName,
                  line.itemName,
                  line.mode.name,
                  line.pcsQty,
                  line.netWeight ?? '',
                  line.allocations
                      .map((a) => a.inwardNo)
                      .where((e) => e.isNotEmpty)
                      .join(', '),
                ],
          ];
          fileName = 'outward-report.csv';
        case 'pi':
          final res = await sl<GetPurchaseOrders>()();
          final list = res.fold(
            onFailure: (f) => throw Exception(f.message),
            onSuccess: (v) => v,
          );
          headers = const [
            'Challan No',
            'Date',
            'Supplier',
            'Subtotal',
            'GST %',
            'GST Amt',
            'Grand Total',
          ];
          rows = [
            for (final po in list)
              [
                po.challanNo,
                formatDisplayDate(po.entryDate),
                po.supplierName,
                po.subtotal.toStringAsFixed(2),
                po.gstEnabled ? po.gstPercent : 0,
                po.gstAmount.toStringAsFixed(2),
                po.grandTotal.toStringAsFixed(2),
              ],
          ];
          fileName = 'purchase-pi-report.csv';
        case 'items':
          final res = await sl<GetCatalogItems>()();
          final list = res.fold(
            onFailure: (f) => throw Exception(f.message),
            onSuccess: (v) => v,
          );
          headers = const [
            'Item Name',
            'Type',
            'Unit',
            'Process',
            'Weight',
            'Current Stock',
            'Description',
          ];
          rows = [
            for (final it in list)
              [
                it.name,
                it.itemType.label,
                it.unitFormat,
                it.process,
                it.weight,
                it.stockQty,
                it.description,
              ],
          ];
          fileName = 'items-report.csv';
        default:
          final res = await sl<GetCustomers>()();
          final list = res.fold(
            onFailure: (f) => throw Exception(f.message),
            onSuccess: (v) => v,
          );
          headers = const [
            'Name',
            'Type',
            'Phone',
            'Email',
            'Assigned Items',
          ];
          rows = [
            for (final p in list)
              [
                p.name,
                p.partyType.label,
                p.phone,
                p.email,
                p.items.map((e) => e.name).join('; '),
              ],
          ];
          fileName = 'parties-report.csv';
      }

      final exportRes = await ReportCsvExporter.exportAndShareCsv(
        fileName: fileName,
        headers: headers,
        rows: rows,
        shareSubject: fileName,
      );
      if (!mounted) return;
      exportRes.fold(
        onFailure: (f) => showWarehouseAlertBanner(
          context,
          title: 'CSV Export Error',
          subtitle: f.message,
        ),
        onSuccess: (_) {},
      );
    } catch (e) {
      if (mounted) {
        showWarehouseAlertBanner(
          context,
          title: 'CSV Export Error',
          subtitle: e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exportingRawKind = null);
      }
    }
  }

  void _applyCurrentMonth(ReportsState state) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, 1);
    final last = DateTime(now.year, now.month + 1, 0);
    _fromCtrl.text = WarehouseDateField.formatIsoDate(first);
    _toCtrl.text = WarehouseDateField.formatIsoDate(last);
    context.read<ReportsBloc>().add(
          ReportFiltersUpdated(
            from: _fromCtrl.text,
            to: _toCtrl.text,
            month: _monthCtrl.text.trim(),
            customerId: _customerId,
            supplierId: _supplierId,
            search: _searchCtrl.text.trim(),
            mode: state.mode,
          ),
        );
  }

  void _applyYearSelection(String year, ReportsState state) {
    setState(() {
      _selectedYear = year;
      if (year == 'all') {
        _fromCtrl.clear();
        _toCtrl.clear();
      } else {
        _fromCtrl.text = '$year-01-01';
        _toCtrl.text = '$year-12-31';
      }
    });
    context.read<ReportsBloc>().add(
          ReportFiltersUpdated(
            from: _fromCtrl.text.trim(),
            to: _toCtrl.text.trim(),
            month: _monthCtrl.text.trim(),
            customerId: _customerId,
            supplierId: _supplierId,
            search: _searchCtrl.text.trim(),
            mode: state.mode,
          ),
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
                  WarehouseSubPageHeader(
                    title: 'Reports & PDFs',
                    subtitle: 'Monthly, party, item, PI & statements',
                    onOpenProfile: widget.onOpenProfile,
                    trailing: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _downloading ? null : () => _downloadPdf(state),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3A12)
                                  .withValues(alpha: 0.10),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: _downloading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.accentOrange,
                                ),
                              )
                            : const AppLucideIcon(
                                LucideGlyph.download,
                                size: 18,
                                color: Color(0xFF1A130E),
                              ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (final tab in const [
                            (ReportType.matrix, false, 'Date × Item Matrix', LucideGlyph.layoutGrid),
                            (ReportType.monthly, false, 'Monthly Summary', LucideGlyph.calendar),
                            (ReportType.customers, false, 'Customer Wise', LucideGlyph.users),
                            (ReportType.items, false, 'Item Wise', LucideGlyph.boxes),
                            (ReportType.pi, false, 'Supplier / PI', LucideGlyph.receipt),
                            (ReportType.statement, false, 'Statement', LucideGlyph.fileText),
                            (null, true, 'CSV Exports', LucideGlyph.download),
                          ]) ...[
                            _ReportTabPill(
                              label: tab.$3,
                              icon: tab.$4,
                              selected: tab.$2
                                  ? _csvTabActive
                                  : (!_csvTabActive && state.type == tab.$1),
                              onTap: () {
                                if (tab.$2) {
                                  setState(() => _csvTabActive = true);
                                } else {
                                  setState(() => _csvTabActive = false);
                                  context
                                      .read<ReportsBloc>()
                                      .add(ReportTypeChanged(tab.$1!));
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.accentOrange,
                      onRefresh: () async => context
                          .read<ReportsBloc>()
                          .add(const ReportsLoaded()),
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          MediaQuery.paddingOf(context).bottom + 28,
                        ),
                        children: [
                          if (_csvTabActive)
                            _CsvExportsSection(
                              exportingKind: _exportingRawKind,
                              onExport: _exportRawCsv,
                            )
                          else ...[
                            _ReportsKpiHeader(
                              type: state.type,
                              mode: state.mode,
                              totals: state.payload.totals,
                              rows: state.payload.rows,
                            ),
                            const SizedBox(height: 12),

                            // Collapsible Report Type & Filter Card
                            WarehouseCard(
                              radius: 20,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(
                                      () =>
                                          _filtersExpanded = !_filtersExpanded,
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor:
                                              AppColors.primaryTint,
                                          child: const AppLucideIcon(
                                            LucideGlyph.slidersHorizontal,
                                            size: 15,
                                            color: AppColors.accentOrange,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Filters & Report Type',
                                                style: AppTypography.cardTitle
                                                    .copyWith(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                state.type == ReportType.matrix
                                                    ? '${state.mode.toUpperCase()} · ${_fromCtrl.text.trim().isNotEmpty ? '${formatDisplayDate(_fromCtrl.text)} → ${formatDisplayDate(_toCtrl.text)}' : 'Current Month'}'
                                                    : '${_selectedYear == 'all' ? 'All Years' : _selectedYear}${_fromCtrl.text.trim().isNotEmpty ? ' · ${formatDisplayDate(_fromCtrl.text)}' : ''}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.meta
                                                    .copyWith(fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _filtersExpanded
                                                    ? 'Hide'
                                                    : 'Show',
                                                style: AppTypography.badge
                                                    .copyWith(
                                                  fontSize: 11,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              AnimatedRotation(
                                                turns: _filtersExpanded
                                                    ? 0.25
                                                    : 0.0,
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                child: const AppLucideIcon(
                                                  LucideGlyph.chevronRight,
                                                  size: 13,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AnimatedCrossFade(
                                    firstChild: const SizedBox.shrink(),
                                    secondChild: Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (state.type ==
                                              ReportType.matrix) ...[
                                    Text(
                                      'REPORT TYPE',
                                      style: AppTypography.badge.copyWith(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SegmentedFilterBar<String>(
                                      selected: state.mode,
                                      onSelected: (m) => context
                                          .read<ReportsBloc>()
                                          .add(ReportFiltersUpdated(mode: m)),
                                      items: const [
                                        FilterSegmentItem(
                                          value: 'inward',
                                          label: 'Inward',
                                        ),
                                        FilterSegmentItem(
                                          value: 'outward',
                                          label: 'Outward',
                                        ),
                                        FilterSegmentItem(
                                          value: 'both',
                                          label: 'Both',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                  ] else if (state.type !=
                                      ReportType.statement) ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: WarehouseSearchableDropdown<
                                              String>(
                                            compact: true,
                                            value: _selectedYear,
                                            hintText: 'All Years',
                                            sheetTitle: 'Year',
                                            searchHint: 'Search year...',
                                            icon: LucideGlyph.calendar,
                                            allowClear: _selectedYear != 'all',
                                            options: const [
                                              SearchableDropdownOption(
                                                value: 'all',
                                                label: 'All Years',
                                              ),
                                              SearchableDropdownOption(
                                                value: '2027',
                                                label: '2027',
                                              ),
                                              SearchableDropdownOption(
                                                value: '2026',
                                                label: '2026',
                                              ),
                                              SearchableDropdownOption(
                                                value: '2025',
                                                label: '2025',
                                              ),
                                            ],
                                            onChanged: (v) =>
                                                _applyYearSelection(
                                              v ?? 'all',
                                              state,
                                            ),
                                          ),
                                        ),
                                        if (state.type ==
                                            ReportType.customers) ...[
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: WarehouseSearchableDropdown<
                                                String>(
                                              compact: true,
                                              value: _balanceStatus,
                                              hintText: 'All Customers',
                                              sheetTitle: 'Balance Status',
                                              searchHint: 'Search status...',
                                              icon: LucideGlyph.users,
                                              allowClear:
                                                  _balanceStatus != 'all',
                                              options: const [
                                                SearchableDropdownOption(
                                                  value: 'all',
                                                  label: 'All Customers',
                                                ),
                                                SearchableDropdownOption(
                                                  value: 'pending',
                                                  label: 'Pending (> 0)',
                                                ),
                                                SearchableDropdownOption(
                                                  value: 'settled',
                                                  label: 'Settled (≤ 0)',
                                                ),
                                              ],
                                              onChanged: (v) => setState(
                                                () =>
                                                    _balanceStatus = v ?? 'all',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Row(
                                    children: [
                                      Expanded(
                                        child: WarehouseDateField(
                                          controller: _fromCtrl,
                                          hintText: 'From',
                                          fillColor: const Color(0xFFF5F6F8),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: WarehouseDateField(
                                          controller: _toCtrl,
                                          hintText: 'To',
                                          fillColor: const Color(0xFFF5F6F8),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      PrimaryActionButton(
                                        expanded: false,
                                        height: 44,
                                        label: 'Filter',
                                        onPressed: () {
                                          context.read<ReportsBloc>().add(
                                                ReportFiltersUpdated(
                                                  from: _fromCtrl.text.trim(),
                                                  to: _toCtrl.text.trim(),
                                                  month:
                                                      _monthCtrl.text.trim(),
                                                  customerId: showCustomerPicker
                                                      ? _customerId
                                                      : null,
                                                  supplierId: showSupplierPicker
                                                      ? _supplierId
                                                      : null,
                                                  search:
                                                      _searchCtrl.text.trim(),
                                                ),
                                              );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      if (state.type ==
                                          ReportType.statement) ...[
                                        SizedBox(
                                          width: 112,
                                          child: TextField(
                                            controller: _monthCtrl,
                                            style: AppTypography.searchInput
                                                .copyWith(fontSize: 12.5),
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor:
                                                  const Color(0xFFF5F6F8),
                                              isDense: true,
                                              hintText: 'YYYY-MM',
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      if (showCustomerPicker)
                                        Expanded(
                                          child:
                                              WarehouseSearchableDropdown<int>(
                                            value: validCustomerId,
                                            hintText: 'All Customers',
                                            sheetTitle: 'Customer Party',
                                            searchHint: 'Search customer...',
                                            icon: LucideGlyph.users,
                                            allowClear: true,
                                            options: customerParties
                                                .map(
                                                  (c) =>
                                                      SearchableDropdownOption<
                                                          int>(
                                                    value: c.id,
                                                    label: c.name,
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (val) => setState(
                                              () => _customerId = val,
                                            ),
                                          ),
                                        )
                                      else if (showSupplierPicker)
                                        Expanded(
                                          child:
                                              WarehouseSearchableDropdown<int>(
                                            value: validSupplierId,
                                            hintText: 'All Suppliers',
                                            sheetTitle: 'Supplier Party',
                                            searchHint: 'Search supplier...',
                                            icon: LucideGlyph.users,
                                            allowClear: true,
                                            options: supplierParties
                                                .map(
                                                  (c) =>
                                                      SearchableDropdownOption<
                                                          int>(
                                                    value: c.id,
                                                    label: c.name,
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (val) => setState(
                                              () => _supplierId = val,
                                            ),
                                          ),
                                        ),
                                      if (state.type == ReportType.matrix) ...[
                                        const SizedBox(width: 8),
                                        SecondaryActionButton(
                                          expanded: false,
                                          height: 44,
                                          label: 'Current Month',
                                          onPressed: () =>
                                              _applyCurrentMonth(state),
                                        ),
                                      ] else if (state.type !=
                                          ReportType.statement) ...[
                                        if (showCustomerPicker ||
                                            showSupplierPicker)
                                          const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: _searchCtrl,
                                            style: AppTypography.searchInput
                                                .copyWith(fontSize: 12.5),
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor:
                                                  const Color(0xFFF5F6F8),
                                              isDense: true,
                                              hintText: 'Search...',
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                        ],
                                      ),
                                    ),
                                    crossFadeState: _filtersExpanded
                                        ? CrossFadeState.showSecond
                                        : CrossFadeState.showFirst,
                                    duration:
                                        const Duration(milliseconds: 220),
                                    sizeCurve: Curves.easeOutCubic,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Light Export PDF / CSV / Share Action Row with CircleAvatar icons
                            Row(
                              children: [
                                Expanded(
                                  child: _ReportActionCircleButton(
                                    label: 'PDF',
                                    icon: LucideGlyph.fileText,
                                    avatarBg: const Color(0xFFFFF1E6),
                                    iconColor: AppColors.accentOrange,
                                    isLoading: _downloading,
                                    onTap: _downloading
                                        ? null
                                        : () => _downloadPdf(state),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _ReportActionCircleButton(
                                    label: 'CSV',
                                    icon: LucideGlyph.download,
                                    avatarBg: const Color(0xFFE3F5EC),
                                    iconColor: AppColors.success,
                                    onTap: _downloading
                                        ? null
                                        : () => _exportTabCsv(state),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _ReportActionCircleButton(
                                    label: 'Share',
                                    icon: LucideGlyph.share2,
                                    avatarBg: const Color(0xFFEEF2FF),
                                    iconColor: const Color(0xFF4F46E5),
                                    onTap: _downloading
                                        ? null
                                        : () => _shareReportLink(state),
                                  ),
                                ),
                              ],
                            ),
                            if (state.type == ReportType.matrix &&
                                (_customerId ?? 0) > 0) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () {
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
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF1E6),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.accentOrange
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const AppLucideIcon(
                                        LucideGlyph.chevronLeft,
                                        size: 16,
                                        color: AppColors.accentOrange,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Back to All Customers',
                                          style:
                                              AppTypography.cardTitle.copyWith(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.accentOrange,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        'Matrix',
                                        style: AppTypography.meta.copyWith(
                                          fontSize: 11,
                                          color: AppColors.accentOrange,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),

                            if (state.loading)
                              const WarehouseListSkeleton(
                                showActionButton: false,
                              )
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
                                title: 'Inward Entries',
                                entries: state.payload.inwardEntries,
                              ),
                              const SizedBox(height: 12),
                              _StatementListCard(
                                title: 'Outward Entries',
                                entries: state.payload.outwardEntries,
                              ),
                            ] else ...[
                              Builder(
                                builder: (_) {
                                  final displayRows =
                                      state.type == ReportType.customers &&
                                              _balanceStatus != 'all'
                                          ? state.payload.rows.where((r) {
                                              final pend = _asReportDouble(
                                                r['pendingNetKg'] ??
                                                    r['pendingKg'],
                                              );
                                              return _balanceStatus == 'pending'
                                                  ? pend > 0.0001
                                                  : pend <= 0.0001;
                                            }).toList()
                                          : state.payload.rows;

                                  if (displayRows.isEmpty) {
                                    return WarehouseEmptyCard(
                                      title: 'No report records',
                                      subtitle: state.type == ReportType.matrix
                                          ? 'Select a customer or adjust dates to view the matrix.'
                                          : 'Try adjusting filters or dates.',
                                    );
                                  }

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (state.type != ReportType.matrix) ...[
                                        _ReportAllocationDonutCard(
                                          type: state.type,
                                          rows: displayRows,
                                        ),
                                        const SizedBox(height: 12),
                                        _ReportVisualChartCard(
                                          type: state.type,
                                          rows: displayRows,
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                          left: 2,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                state.type == ReportType.matrix
                                                    ? 'All Customers — ${state.mode.toUpperCase()}'
                                                    : '${state.type.label} Breakdown',
                                                style: AppTypography
                                                    .sectionTitle
                                                    .copyWith(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.homeInk,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${displayRows.length} rows',
                                              style: AppTypography.meta,
                                            ),
                                          ],
                                        ),
                                      ),
                                      ...displayRows.map((row) {
                                        final rowCustomerId = int.tryParse(
                                          (row['customerId'] ??
                                                  row['id'] ??
                                                  '')
                                              .toString(),
                                        );
                                        final canTapMatrixCustomer =
                                            state.type == ReportType.matrix &&
                                                (_customerId ?? 0) <= 0 &&
                                                rowCustomerId != null &&
                                                rowCustomerId > 0;
                                        final rawTitle = (row['name'] ??
                                                row['customerName'] ??
                                                row['supplierName'] ??
                                                row['itemName'] ??
                                                row['date'] ??
                                                row['entryDate'] ??
                                                row['month'] ??
                                                'Row')
                                            .toString();
                                        final title =
                                            formatDisplayDate(rawTitle);

                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: _StructuredReportRowCard(
                                            title: title,
                                            row: row,
                                            type: state.type,
                                            matrixMode: state.mode,
                                            showChevron: canTapMatrixCustomer,
                                            onTapPdf: (state.type ==
                                                        ReportType.monthly &&
                                                    row['month'] != null)
                                                ? () =>
                                                    _downloadRowStatementPdf(
                                                      month: row['month']
                                                          .toString(),
                                                      fileName:
                                                          'statement-${row['month']}.pdf',
                                                    )
                                                : (state.type ==
                                                            ReportType
                                                                .customers &&
                                                        rowCustomerId != null &&
                                                        rowCustomerId > 0)
                                                    ? () =>
                                                        _downloadRowStatementPdf(
                                                          customerId:
                                                              rowCustomerId,
                                                          fileName:
                                                              'statement-customer-$rowCustomerId.pdf',
                                                        )
                                                    : null,
                                            onTap: canTapMatrixCustomer
                                                ? () {
                                                    setState(
                                                      () => _customerId =
                                                          rowCustomerId,
                                                    );
                                                    context
                                                        .read<ReportsBloc>()
                                                        .add(
                                                          ReportFiltersUpdated(
                                                            from: _fromCtrl.text
                                                                .trim(),
                                                            to: _toCtrl.text
                                                                .trim(),
                                                            month: _monthCtrl
                                                                .text
                                                                .trim(),
                                                            customerId:
                                                                rowCustomerId,
                                                            search: _searchCtrl
                                                                .text
                                                                .trim(),
                                                            mode: state.mode,
                                                          ),
                                                        );
                                                  }
                                                : null,
                                          ),
                                        );
                                      }),
                                      if (state.type == ReportType.matrix &&
                                          state.mode == 'both' &&
                                          displayRows.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        _MatrixBothSummaryBar(
                                          rows: displayRows,
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ],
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

double _asReportDouble(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;

String _fmtCompactNum(dynamic value, {bool currency = false, String suffix = ''}) {
  if (value == null) return '-';
  final numVal = value is num ? value.toDouble() : double.tryParse(value.toString());
  if (numVal == null) return value.toString();
  final isWhole = (numVal - numVal.roundToDouble()).abs() < 0.005;
  final formatted = isWhole
      ? numVal.round().toString()
      : numVal.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return '${currency ? '₹' : ''}$formatted$suffix';
}

String _humanizeKey(String raw) {
  return switch (raw) {
    'inwardPcs' || 'totalInwardPcs' => 'In (pcs)',
    'outwardPcs' || 'totalOutwardPcs' => 'Out (pcs)',
    'pendingPcs' || 'totalPendingPcs' => 'Bal (pcs)',
    'inwardKg' || 'inwardNetKg' || 'totalInwardKg' || 'totalInwardNetKg' => 'In (kg)',
    'outwardKg' || 'outwardNetKg' || 'totalOutwardKg' || 'totalOutwardNetKg' => 'Out (kg)',
    'pendingKg' || 'pendingNetKg' || 'totalPendingKg' || 'totalPendingNetKg' => 'Bal (kg)',
    'inwardCtn' || 'totalInwardCtn' => 'In CTN',
    'outwardCtn' || 'totalOutwardCtn' => 'Out CTN',
    'pendingCtn' || 'totalPendingCtn' => 'Bal CTN',
    'inwardCount' || 'totalInwards' => 'Inward #',
    'outwardCount' || 'totalOutwards' => 'Outward #',
    'subtotal' || 'totalSubtotal' => 'Subtotal',
    'gstAmount' || 'gstTotal' || 'totalGst' => 'GST',
    'grandTotal' || 'totalGrandTotal' => 'Total',
    'piCount' || 'count' || 'totalCount' => 'Count',
    'inwardQty' => 'In Qty',
    'outwardQty' => 'Out Qty',
    'pendingQty' => 'Bal Qty',
    _ => raw
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .replaceAll('_', ' ')
        .trim(),
  };
}

bool _isCurrencyKey(String key) {
  final k = key.toLowerCase();
  return k.contains('total') && !k.contains('pcs') && !k.contains('kg') && !k.contains('ctn') && !k.contains('count') && !k.contains('qty') && !k.contains('inward') && !k.contains('outward') ||
      k.contains('subtotal') ||
      k.contains('gst') ||
      k.contains('amount') ||
      k.contains('rate');
}

class _ReportActionCircleButton extends StatelessWidget {
  const _ReportActionCircleButton({
    required this.label,
    required this.icon,
    required this.avatarBg,
    required this.iconColor,
    this.isLoading = false,
    this.onTap,
  });

  final String label;
  final LucideGlyph icon;
  final Color avatarBg;
  final Color iconColor;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF111827).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: avatarBg,
              child: isLoading
                  ? SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: iconColor,
                      ),
                    )
                  : AppLucideIcon(icon, size: 14, color: iconColor),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.visible,
                style: AppTypography.cardTitle.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportTabPill extends StatelessWidget {
  const _ReportTabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final LucideGlyph icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF1E6) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.accentOrange : AppColors.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLucideIcon(
              icon,
              size: 15,
              color: selected ? AppColors.accentOrange : AppColors.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: AppTypography.badge.copyWith(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color:
                    selected ? AppColors.accentOrange : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportsKpiHeader extends StatelessWidget {
  const _ReportsKpiHeader({
    required this.type,
    required this.mode,
    required this.totals,
    required this.rows,
  });

  final ReportType type;
  final String mode;
  final Map<String, dynamic> totals;
  final List<Map<String, dynamic>> rows;

  double _sumRows(List<String> keys) {
    var total = 0.0;
    for (final r in rows) {
      for (final k in keys) {
        if (r[k] != null) {
          total += _asReportDouble(r[k]);
          break;
        }
      }
    }
    return total;
  }

  double _totalVal(List<String> keys, {List<String>? fallbackRowKeys}) {
    for (final k in keys) {
      if (totals[k] != null) return _asReportDouble(totals[k]);
    }
    if (fallbackRowKeys != null) return _sumRows(fallbackRowKeys);
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    if (type == ReportType.matrix) {
      final isOutward = mode == 'outward';
      final wt = isOutward
          ? _totalVal(
              ['totalOutwardNetKg', 'totalOutwardKg', 'outwardKg'],
              fallbackRowKeys: ['outwardNetKg', 'outwardKg'],
            )
          : _totalVal(
              ['totalInwardNetKg', 'totalInwardKg', 'inwardKg'],
              fallbackRowKeys: ['inwardNetKg', 'inwardKg'],
            );
      final pcs = isOutward
          ? _totalVal(
              ['totalOutwardPcs', 'outwardPcs'],
              fallbackRowKeys: ['outwardPcs', 'totalOutwardPcs'],
            )
          : _totalVal(
              ['totalInwardPcs', 'inwardPcs'],
              fallbackRowKeys: ['inwardPcs', 'totalInwardPcs'],
            );

      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ReportKpiTile(
                  title: 'Active Customers',
                  value: '${rows.length}',
                  subtitle: 'Selected range',
                  icon: LucideGlyph.users,
                  iconBg: const Color(0xFFF1F3F6),
                  iconColor: AppColors.homeInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportKpiTile(
                  title: isOutward ? 'Outward Net Wt' : 'Inward Net Wt',
                  value: '${wt.toStringAsFixed(3)} kg',
                  subtitle: '${rows.length} rows',
                  icon: LucideGlyph.arrowDownToLine,
                  iconBg: const Color(0xFFE3F5EC),
                  iconColor: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: _ReportKpiTile(
              title: isOutward ? 'Total Outward PCS' : 'Total Inward PCS',
              value: '${pcs.round()} pcs',
              subtitle: 'Total pieces in selected range',
              icon: LucideGlyph.truck,
              iconBg: AppColors.primaryTint,
              iconColor: AppColors.accentOrange,
            ),
          ),
        ],
      );
    }

    final inWt = _totalVal(
      ['totalInwardNetKg', 'totalInwardKg', 'inwardNetKg', 'inwardKg'],
      fallbackRowKeys: ['inwardNetKg', 'inwardKg'],
    );
    final outWt = _totalVal(
      ['totalOutwardNetKg', 'totalOutwardKg', 'outwardNetKg', 'outwardKg'],
      fallbackRowKeys: ['outwardNetKg', 'outwardKg'],
    );
    final pendWt = totals['totalPendingNetKg'] != null ||
            totals['pendingNetKg'] != null
        ? _totalVal(['totalPendingNetKg', 'pendingNetKg', 'pendingKg'])
        : (inWt - outWt);
    final piVal = _totalVal(
      ['totalGrandTotal', 'grandTotal', 'piValue', 'totalPiValue'],
      fallbackRowKeys: ['grandTotal', 'piValue'],
    );
    final inCount = _totalVal(
      ['totalInwards', 'inwardCount'],
      fallbackRowKeys: ['inwardCount'],
    ).round();
    final outCount = _totalVal(
      ['totalOutwards', 'outwardCount'],
      fallbackRowKeys: ['outwardCount'],
    ).round();
    final piCount = _totalVal(
      ['totalPiCount', 'piCount', 'count'],
      fallbackRowKeys: ['piCount', 'count'],
    ).round();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ReportKpiTile(
                title: 'Total Inward Net Wt',
                value: '${inWt.toStringAsFixed(3)} kg',
                subtitle: '$inCount entries',
                icon: LucideGlyph.arrowDownToLine,
                iconBg: const Color(0xFFF1F3F6),
                iconColor: AppColors.homeInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ReportKpiTile(
                title: 'Total Outward Net Wt',
                value: '${outWt.toStringAsFixed(3)} kg',
                subtitle: '$outCount entries',
                icon: LucideGlyph.truck,
                iconBg: const Color(0xFFE3F5EC),
                iconColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _ReportKpiTile(
                title: 'Pending Net Wt',
                value: '${pendWt.toStringAsFixed(3)} kg',
                valueColor: AppColors.accentOrange,
                subtitle: 'Inward − Outward',
                icon: LucideGlyph.alertTriangle,
                iconBg: AppColors.primaryTint,
                iconColor: AppColors.accentOrange,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ReportKpiTile(
                title: 'Purchase (PI) Value',
                value: '₹${piVal.toStringAsFixed(2)}',
                subtitle: '$piCount challans',
                icon: LucideGlyph.receipt,
                iconBg: const Color(0xFFFFF4E0),
                iconColor: const Color(0xFFD97706),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReportKpiTile extends StatelessWidget {
  const _ReportKpiTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.valueColor = AppColors.homeInk,
  });

  final String title;
  final String value;
  final String subtitle;
  final LucideGlyph icon;
  final Color iconBg;
  final Color iconColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      radius: 18,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  style: AppTypography.meta.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppLucideIcon(icon, size: 14, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.statValue.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            style: AppTypography.meta.copyWith(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CsvExportsSection extends StatelessWidget {
  const _CsvExportsSection({
    required this.exportingKind,
    required this.onExport,
  });

  final String? exportingKind;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) {
    const specs = [
      (
        'inward',
        'Inward Report',
        'Inward No, Date, Customer, Status, Item, Mode, Qty, Net/Gross Wt, CTN',
        LucideGlyph.arrowDownToLine,
      ),
      (
        'outward',
        'Outward Report',
        'Outward No, Date, Customer, Item, Mode, Qty, Net Wt, Inward No (Linked)',
        LucideGlyph.truck,
      ),
      (
        'pi',
        'Purchase (PI) Report',
        'Challan No, Date, Supplier, Subtotal, GST %, GST Amt, Grand Total',
        LucideGlyph.receipt,
      ),
      (
        'items',
        'Items Report',
        'Item Name, Type, Unit, Process, Weight, Current Stock, Description',
        LucideGlyph.boxes,
      ),
      (
        'parties',
        'Parties Report',
        'Name, Type (Customer/Supplier), Phone, Email, Assigned Items',
        LucideGlyph.users,
      ),
    ];

    return WarehouseCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Download Raw CSV Reports',
            style: AppTypography.sectionTitle.copyWith(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.homeInk,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Export clean CSV snapshots directly from live database.',
            style: AppTypography.meta.copyWith(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < specs.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: Color(0xFFF1F2F4)),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppLucideIcon(
                    specs[i].$4,
                    size: 17,
                    color: AppColors.accentOrange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        specs[i].$2,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        specs[i].$3,
                        style: AppTypography.meta.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PrimaryActionButton(
                  expanded: false,
                  height: 38,
                  icon: LucideGlyph.download,
                  label: 'CSV',
                  isLoading: exportingKind == specs[i].$1,
                  onPressed: exportingKind != null
                      ? null
                      : () => onExport(specs[i].$1),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Structured scannable row card replacing raw `key: value · key: value` text walls.
class _StructuredReportRowCard extends StatelessWidget {
  const _StructuredReportRowCard({
    required this.title,
    required this.row,
    required this.type,
    this.matrixMode = 'both',
    this.showChevron = false,
    this.onTap,
    this.onTapPdf,
  });

  final String title;
  final Map<String, dynamic> row;
  final ReportType type;
  final String matrixMode;
  final bool showChevron;
  final VoidCallback? onTap;
  final VoidCallback? onTapPdf;

  static double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static List<String> _strList(dynamic v) {
    if (v is List) {
      return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    if (v != null && v.toString().trim().isNotEmpty) {
      return [v.toString().trim()];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    const skipKeys = {
      'id',
      'customerId',
      'supplierId',
      'itemId',
      'name',
      'customerName',
      'supplierName',
      'itemName',
      'date',
      'entryDate',
      'month',
      'inwardNos',
      'outwardNos',
    };

    final inwardNos = _strList(row['inwardNos']);
    final outwardNos = _strList(row['outwardNos']);
    final isMatrixBoth = type == ReportType.matrix && matrixMode == 'both';
    // Strict 30 Dec rule: in `both` mode show ONLY Inward No (hide Outward No).
    final voucherLabel = isMatrixBoth || matrixMode == 'inward'
        ? (inwardNos.isNotEmpty ? 'IN: ${inwardNos.join(', ')}' : '')
        : (outwardNos.isNotEmpty ? 'OUT: ${outwardNos.join(', ')}' : '');

    final inPcs = _num(row['inwardPcs'] ?? row['totalInwardPcs'] ?? row['inPcs']);
    final outPcs = _num(row['outwardPcs'] ?? row['totalOutwardPcs'] ?? row['outPcs']);
    final diffPcs = row['diffPcs'] != null ? _num(row['diffPcs']) : (inPcs - outPcs);
    final inKg = _num(row['inwardKg'] ?? row['inwardNetKg'] ?? row['totalInwardKg'] ?? row['inKg']);
    final outKg = _num(row['outwardKg'] ?? row['outwardNetKg'] ?? row['totalOutwardKg'] ?? row['outKg']);
    final diffKg = row['diffKg'] != null ? _num(row['diffKg']) : (inKg - outKg);

    String badgeText = '';
    if (type == ReportType.pi) {
      final total = row['grandTotal'] ?? row['subtotal'];
      if (total != null) {
        badgeText = _fmtCompactNum(total, currency: true);
      }
    } else if (isMatrixBoth) {
      badgeText = 'Diff ${_fmtCompactNum(diffPcs)}p / ${_fmtCompactNum(diffKg)}kg';
    } else {
      final pending = row['pendingNetKg'] ??
          row['pendingKg'] ??
          row['pendingPcs'] ??
          row['pendingQty'];
      if (pending != null) {
        final unit = (row['pendingNetKg'] != null || row['pendingKg'] != null)
            ? ' kg'
            : (row['pendingPcs'] != null ? ' pcs' : '');
        badgeText = 'Bal ${_fmtCompactNum(pending, suffix: unit)}';
      }
    }

    final metrics = row.entries
        .where((e) => !skipKeys.contains(e.key) && e.value != null && e.value is! List && e.value is! Map)
        .take(3)
        .toList();

    return WarehouseCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      style: AppTypography.cardTitle.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    if (voucherLabel.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        voucherLabel,
                        maxLines: 2,
                        style: AppTypography.recordId.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),
              if (showChevron) ...[
                const SizedBox(width: 8),
                const AppLucideIcon(
                  LucideGlyph.chevronRight,
                  size: 16,
                  color: AppColors.accentOrange,
                ),
              ],
            ],
          ),
          if (badgeText.isNotEmpty || onTapPdf != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (badgeText.isNotEmpty)
                  StatusPill(
                    label: badgeText,
                    tone: type == ReportType.pi
                        ? StatusTone.warning
                        : (isMatrixBoth
                            ? (diffPcs > 0 || diffKg > 0
                                ? StatusTone.info
                                : StatusTone.success)
                            : StatusTone.neutral),
                  ),
                if (onTapPdf != null)
                  GestureDetector(
                    onTap: onTapPdf,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1E6),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color:
                              AppColors.accentOrange.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppLucideIcon(
                            LucideGlyph.fileText,
                            size: 12,
                            color: AppColors.accentOrange,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Row PDF',
                            style: AppTypography.badge.copyWith(
                              fontSize: 10.5,
                              color: AppColors.accentOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (isMatrixBoth) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MatrixMiniStat(
                      label: 'IN',
                      value: '${_fmtCompactNum(inPcs)}p · ${_fmtCompactNum(inKg)}kg',
                      color: AppColors.homeOrangeStrong,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: const Color(0xFFE5E7EB),
                  ),
                  Expanded(
                    child: _MatrixMiniStat(
                      label: 'OUT',
                      value: '${_fmtCompactNum(outPcs)}p · ${_fmtCompactNum(outKg)}kg',
                      color: AppColors.info,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: const Color(0xFFE5E7EB),
                  ),
                  Expanded(
                    child: _MatrixMiniStat(
                      label: 'DIFF',
                      value: '${_fmtCompactNum(diffPcs)}p · ${_fmtCompactNum(diffKg)}kg',
                      color: (diffPcs > 0 || diffKg > 0)
                          ? AppColors.warning
                          : AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (metrics.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < metrics.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 24,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: const Color(0xFFE5E7EB),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _humanizeKey(metrics[i].key),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.badge.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _fmtCompactNum(
                              metrics[i].value,
                              currency: _isCurrencyKey(metrics[i].key),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardTitle.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Reference 1 style Allocation Donut Ring showing top share percentages.
class _ReportAllocationDonutCard extends StatelessWidget {
  const _ReportAllocationDonutCard({
    required this.type,
    required this.rows,
  });

  final ReportType type;
  final List<Map<String, dynamic>> rows;

  static const _palette = [
    Color(0xFFEA580C),
    Color(0xFF0284C7),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
  ];

  @override
  Widget build(BuildContext context) {
    final isPi = type == ReportType.pi;
    final items = rows
        .map((row) {
          final label = (row['month'] ??
                  row['customerName'] ??
                  row['supplierName'] ??
                  row['itemName'] ??
                  row['name'] ??
                  'Row')
              .toString();
          final val = isPi
              ? _asReportDouble(row['grandTotal'] ?? row['subtotal'])
              : _asReportDouble(
                  row['inwardNetKg'] ??
                      row['inwardKg'] ??
                      row['inwardPcs'] ??
                      row['inwardQty'],
                );
          return (label: label, value: val < 0 ? 0.0 : val);
        })
        .where((e) => e.value > 0)
        .toList();

    if (items.isEmpty) return const SizedBox.shrink();
    items.sort((a, b) => b.value.compareTo(a.value));
    final top = items.take(4).toList();
    final total = top.fold<double>(0.0, (s, e) => s + e.value);
    if (total <= 0) return const SizedBox.shrink();

    final allowMotion = AppMotion.enabled(context);

    return WarehouseCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isPi ? 'Purchase Share' : '${type.label} Share',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              Text(
                'Top ${top.length}',
                style: AppTypography.meta,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: allowMotion ? 0.0 : 1.0, end: 1.0),
                duration: allowMotion
                    ? const Duration(milliseconds: 900)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) {
                  return SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: _ShareDonutPainter(
                        values: top.map((e) => e.value / total).toList(),
                        colors: _palette,
                        progress: progress,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _fmtCompactNum(total, currency: isPi),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.statValue.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.homeInk,
                              ),
                            ),
                            Text(
                              'Total',
                              style: AppTypography.badge.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < top.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _palette[i % _palette.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              top[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.meta.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${((top[i].value / total) * 100).toStringAsFixed(1)}%',
                            style: AppTypography.cardTitle.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeInk,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShareDonutPainter extends CustomPainter {
  const _ShareDonutPainter({
    required this.values,
    required this.colors,
    required this.progress,
  });

  final List<double> values;
  final List<Color> colors;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = const Color(0xFFF2F3F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    var startAngle = -math.pi / 2;
    const gap = 0.06;
    for (var i = 0; i < values.length; i++) {
      final sweep = (math.pi * 2 * values[i] * progress) - gap;
      if (sweep <= 0.02) {
        startAngle += math.pi * 2 * values[i] * progress;
        continue;
      }
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        sweep,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.butt
          ..strokeWidth = stroke,
      );
      startAngle += math.pi * 2 * values[i] * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _ShareDonutPainter old) =>
      old.progress != progress || old.values != values;
}

class _ReportVisualChartCard extends StatelessWidget {
  const _ReportVisualChartCard({
    required this.type,
    required this.rows,
  });

  final ReportType type;
  final List<Map<String, dynamic>> rows;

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
        final sub = _asReportDouble(row['subtotal'] ?? row['grandTotal']);
        final gst = _asReportDouble(row['gstAmount'] ?? row['gstTotal']);
        return (label: label, a: sub, b: gst);
      }
      final a = _asReportDouble(
        row['inwardKg'] ??
            row['inwardNetKg'] ??
            row['inwardPcs'] ??
            row['inwardQty'],
      );
      final b = _asReportDouble(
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
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${type.label} Comparison',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              Text(
                'Top ${parsed.length}',
                style: AppTypography.meta,
              ),
            ],
          ),
          const SizedBox(height: 14),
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
                          Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 8,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              Container(
                                width: 8,
                                height: hA,
                                decoration: BoxDecoration(
                                  color: isPi
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFFEA580C),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 4),
                          Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 8,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              Container(
                                width: 8,
                                height: hB,
                                decoration: BoxDecoration(
                                  color: isPi
                                      ? const Color(0xFFEA580C)
                                      : const Color(0xFF0284C7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.badge.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isPi ? const Color(0xFF2563EB) : const Color(0xFFEA580C),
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
                  color: isPi ? const Color(0xFFEA580C) : const Color(0xFF0284C7),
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
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              StatusPill(
                label: '${entries.length}',
                tone: StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            Text('No entries in selected period.', style: AppTypography.meta)
          else
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFF1F3F6),
                  ),
                ),
              Builder(
                builder: (_) {
                  final row = entries[i];
                  final ref = (row['inwardNo'] ?? row['outwardNo'] ?? '').toString();
                  final party = (row['customerName'] ?? '').toString();
                  final date = formatDisplayDate(
                    (row['entryDate'] ?? '').toString(),
                  );
                  final status = (row['status'] ?? '').toString();
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              party.isNotEmpty ? party : ref,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.homeInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (ref.isNotEmpty && party.isNotEmpty) ref,
                                if (date.isNotEmpty) date,
                              ].join(' · '),
                              style: AppTypography.recordId.copyWith(
                                fontSize: 11,
                                color: AppColors.accentOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (status.isNotEmpty)
                        StatusPill(
                          label: status.toUpperCase(),
                          tone: status.toLowerCase() == 'completed'
                              ? StatusTone.success
                              : status.toLowerCase() == 'partial'
                                  ? StatusTone.info
                                  : StatusTone.warning,
                        ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _MatrixMiniStat extends StatelessWidget {
  const _MatrixMiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.badge.copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.homeInk,
          ),
        ),
      ],
    );
  }
}

class _MatrixBothSummaryBar extends StatelessWidget {
  const _MatrixBothSummaryBar({required this.rows});

  final List<Map<String, dynamic>> rows;

  static double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    double totalInPcs = 0;
    double totalOutPcs = 0;
    double totalInKg = 0;
    double totalOutKg = 0;
    for (final r in rows) {
      totalInPcs += _num(r['inwardPcs'] ?? r['totalInwardPcs'] ?? r['inPcs']);
      totalOutPcs += _num(r['outwardPcs'] ?? r['totalOutwardPcs'] ?? r['outPcs']);
      totalInKg += _num(r['inwardKg'] ?? r['inwardNetKg'] ?? r['totalInwardKg'] ?? r['inKg']);
      totalOutKg += _num(r['outwardKg'] ?? r['outwardNetKg'] ?? r['totalOutwardKg'] ?? r['outKg']);
    }
    final diffPcs = totalInPcs - totalOutPcs;
    final diffKg = totalInKg - totalOutKg;

    return WarehouseCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      color: const Color(0xFFFFF4EA),
      child: Row(
        children: [
          Expanded(
            child: _MatrixMiniStat(
              label: 'Total Inward',
              value: '${_fmtCompactNum(totalInPcs)}p · ${_fmtCompactNum(totalInKg)}kg',
              color: AppColors.homeOrangeStrong,
            ),
          ),
          Container(
            width: 1,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.homeOrange.withValues(alpha: 0.25),
          ),
          Expanded(
            child: _MatrixMiniStat(
              label: '− Total Outward',
              value: '${_fmtCompactNum(totalOutPcs)}p · ${_fmtCompactNum(totalOutKg)}kg',
              color: AppColors.info,
            ),
          ),
          Container(
            width: 1,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.homeOrange.withValues(alpha: 0.25),
          ),
          Expanded(
            child: _MatrixMiniStat(
              label: '= Difference',
              value: '${_fmtCompactNum(diffPcs)}p · ${_fmtCompactNum(diffKg)}kg',
              color: (diffPcs > 0 || diffKg > 0)
                  ? AppColors.warning
                  : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}
