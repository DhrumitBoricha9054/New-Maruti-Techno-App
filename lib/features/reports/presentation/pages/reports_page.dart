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
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';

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
      if (state.type == ReportType.matrix) 'mode': state.mode,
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
    final isMatrixDetail =
        state.type == ReportType.matrix && (_customerId ?? 0) > 0;
    final pdfType = isMatrixDetail
        ? 'matrix_customer'
        : isStatement
            ? 'statement'
            : 'summary';
    final extra = <String, dynamic>{
      if (!isStatement && !isMatrixDetail) 'type': state.type.apiValue,
      if (state.type == ReportType.matrix) 'mode': state.mode,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_supplierId != null) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
    };
    final fallbackPath = isMatrixDetail
        ? '/api/reports/matrix/customer/$_customerId/pdf'
        : isStatement
            ? '/api/reports/pdf/statement'
            : '/api/reports/pdf/summary';
    final fallbackQuery = <String, dynamic>{
      if (!isStatement && !isMatrixDetail) 'type': state.type.apiValue,
      if (state.type == ReportType.matrix) 'mode': state.mode,
      if (_fromCtrl.text.trim().isNotEmpty) 'from': _fromCtrl.text.trim(),
      if (_toCtrl.text.trim().isNotEmpty) 'to': _toCtrl.text.trim(),
      if (isStatement && _monthCtrl.text.trim().isNotEmpty)
        'month': _monthCtrl.text.trim(),
      if (_customerId != null && !isMatrixDetail) 'customerId': _customerId,
      if (_supplierId != null && !isMatrixDetail) 'supplierId': _supplierId,
      if (_searchCtrl.text.trim().isNotEmpty && !isMatrixDetail)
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
                          // Clean structured Filter Card
                          WarehouseCard(
                            radius: 22,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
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
                                        width: 112,
                                        child: TextField(
                                          controller: _monthCtrl,
                                          style: AppTypography.searchInput
                                              .copyWith(fontSize: 12.5),
                                          decoration: InputDecoration(
                                            filled: true,
                                            fillColor: const Color(0xFFF5F6F8),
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
                                        child: WarehouseSearchableDropdown<int>(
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
                                        child: WarehouseSearchableDropdown<int>(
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
                                    if (!showSupplierPicker &&
                                        state.type != ReportType.statement) ...[
                                      if (showCustomerPicker)
                                        const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _searchCtrl,
                                          style: AppTypography.searchInput
                                              .copyWith(fontSize: 12.5),
                                          decoration: InputDecoration(
                                            filled: true,
                                            fillColor: const Color(0xFFF5F6F8),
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
                                    ] else if (showSupplierPicker) ...[
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _searchCtrl,
                                          style: AppTypography.searchInput
                                              .copyWith(fontSize: 12.5),
                                          decoration: InputDecoration(
                                            filled: true,
                                            fillColor: const Color(0xFFF5F6F8),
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
                          const SizedBox(height: 12),

                          if (state.type == ReportType.matrix) ...[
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
                            const SizedBox(height: 12),
                          ],

                          // Export / Share Action Row
                          if (state.type == ReportType.matrix &&
                              (_customerId ?? 0) > 0) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: PrimaryActionButton(
                                    label: 'PDF',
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
                                    label: 'Share',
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
                              child: GestureDetector(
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryTint,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const AppLucideIcon(
                                        LucideGlyph.chevronLeft,
                                        size: 14,
                                        color: AppColors.accentOrange,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'All Matrix Customers',
                                        style: AppTypography.badge.copyWith(
                                          color: AppColors.accentOrange,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ] else if (state.type != ReportType.matrix) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: PrimaryActionButton(
                                    label: state.type == ReportType.statement
                                        ? 'Statement PDF'
                                        : '${state.type.label} PDF',
                                    icon: LucideGlyph.fileText,
                                    isLoading: _downloading,
                                    onPressed: () => _downloadPdf(state),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SecondaryActionButton(
                                  expanded: false,
                                  label: 'Share',
                                  icon: LucideGlyph.share2,
                                  onPressed: _downloading
                                      ? null
                                      : () => _shareReportLink(state),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Structured Portfolio-style Totals Summary Card
                          if (state.payload.totals.isNotEmpty) ...[
                            _StructuredTotalsCard(
                              totals: state.payload.totals,
                            ),
                            const SizedBox(height: 14),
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
                              title: 'Inward Entries',
                              entries: state.payload.inwardEntries,
                            ),
                            const SizedBox(height: 12),
                            _StatementListCard(
                              title: 'Outward Entries',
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
                              _ReportAllocationDonutCard(
                                type: state.type,
                                rows: state.payload.rows,
                              ),
                              const SizedBox(height: 12),
                              _ReportVisualChartCard(
                                type: state.type,
                                rows: state.payload.rows,
                              ),
                              const SizedBox(height: 14),
                            ],
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8, left: 2),
                              child: Row(
                                children: [
                                  Text(
                                    '${state.type.label} Breakdown',
                                    style: AppTypography.sectionTitle.copyWith(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.homeInk,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${state.payload.rows.length} rows',
                                    style: AppTypography.meta,
                                  ),
                                ],
                              ),
                            ),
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
                              final rawTitle = (row['name'] ??
                                      row['customerName'] ??
                                      row['supplierName'] ??
                                      row['itemName'] ??
                                      row['date'] ??
                                      row['entryDate'] ??
                                      row['month'] ??
                                      'Row')
                                  .toString();
                              final title = formatDisplayDate(rawTitle);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _StructuredReportRowCard(
                                  title: title,
                                  row: row,
                                  type: state.type,
                                  matrixMode: state.mode,
                                  showChevron: canTapMatrixCustomer,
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
                                state.payload.rows.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _MatrixBothSummaryBar(
                                rows: state.payload.rows,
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

/// Reference 1 Portfolio Overview style summary card with clean key-value rows
/// inside a pure white card + soft inner tinted breakdown box.
class _StructuredTotalsCard extends StatelessWidget {
  const _StructuredTotalsCard({required this.totals});

  final Map<String, dynamic> totals;

  @override
  Widget build(BuildContext context) {
    final entries = totals.entries
        .where((e) => e.value != null && e.value.toString().trim().isNotEmpty)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    final primary = entries.take(2).toList();
    final secondary = entries.skip(2).take(6).toList();

    return WarehouseCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < primary.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _humanizeKey(primary[i].key),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    _fmtCompactNum(
                      primary[i].value,
                      currency: _isCurrencyKey(primary[i].key),
                    ),
                    style: AppTypography.statValue.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: i == 0
                          ? AppColors.accentOrange
                          : AppColors.homeInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (secondary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < secondary.length; i++) ...[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 7),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFEBECEF),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _humanizeKey(secondary[i].key),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.meta.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          _fmtCompactNum(
                            secondary[i].value,
                            currency: _isCurrencyKey(secondary[i].key),
                          ),
                          style: AppTypography.cardTitle.copyWith(
                            fontSize: 12.5,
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
  });

  final String title;
  final Map<String, dynamic> row;
  final ReportType type;
  final String matrixMode;
  final bool showChevron;
  final VoidCallback? onTap;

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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    if (voucherLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        voucherLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.recordId.copyWith(fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              if (badgeText.isNotEmpty) ...[
                const SizedBox(width: 8),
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
              ],
              if (showChevron) ...[
                const SizedBox(width: 6),
                const AppLucideIcon(
                  LucideGlyph.chevronRight,
                  size: 16,
                  color: AppColors.accentOrange,
                ),
              ],
            ],
          ),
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
