import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';

/// Employees, Daily Attendance, Advances (Upad), and Salary Slips & PDFs (`/api/employees`).
class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  final Map<int, TextEditingController> _hourCtrls = {};

  @override
  void dispose() {
    for (final c in _hourCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _openPdf(String path, String fileName) async {
    final res = await sl<PdfDownloadService>().openRemotePdf(
      path: path,
      fileName: fileName,
    );
    if (!mounted) return;
    res.fold(
      onFailure: (f) => showWarehouseAlertBanner(
        context,
        title: 'PDF Error',
        subtitle: f.message,
      ),
      onSuccess: (_) {},
    );
  }

  Future<void> _showEmployeeForm({Employee? existing}) async {
    final bloc = context.read<EmployeesBloc>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    // Spec 25 Dec: Add Employee Hourly Rate starts EMPTY (no default 60); blank saves as 0.
    final rateCtrl = TextEditingController(
      text: existing != null ? existing.hourlyRate.toString() : '',
    );
    final desigCtrl = TextEditingController(text: existing?.designation ?? '');
    final initialName = nameCtrl.text;
    final initialPhone = phoneCtrl.text;
    final initialRate = rateCtrl.text;
    final initialDesig = desigCtrl.text;

    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () =>
          nameCtrl.text != initialName ||
          phoneCtrl.text != initialPhone ||
          rateCtrl.text != initialRate ||
          desigCtrl.text != initialDesig,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: existing == null ? 'Add Employee' : 'Edit ${existing.name}',
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
              const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      style: AppTypography.searchInput,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        isDense: true,
                        hintText: 'Full Name *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            style: AppTypography.searchInput,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              hintText: 'Phone',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: rateCtrl,
                            style: AppTypography.searchInput,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              labelText: 'Hourly Rate',
                              hintText: '0.00',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: desigCtrl,
                      style: AppTypography.searchInput,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        isDense: true,
                        hintText: 'Designation (optional)',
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
                            label: existing == null ? 'Create' : 'Save',
                            onPressed: () {
                              final rate =
                                  double.tryParse(rateCtrl.text.trim()) ?? 0.0;
                              if (existing == null) {
                                bloc.add(
                                  EmployeeCreated(
                                    name: nameCtrl.text,
                                    phone: phoneCtrl.text,
                                    hourlyRate: rate,
                                    designation: desigCtrl.text,
                                  ),
                                );
                              } else {
                                bloc.add(
                                  EmployeeUpdated(
                                    id: existing.id,
                                    name: nameCtrl.text,
                                    phone: phoneCtrl.text,
                                    hourlyRate: rate,
                                    designation: desigCtrl.text,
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
  }

  Future<void> _showAdvanceForm(List<Employee> employees) async {
    if (employees.isEmpty) return;
    final bloc = context.read<EmployeesBloc>();
    int selectedId = employees.first.id;
    final now = DateTime.now();
    final dateCtrl = TextEditingController(
      text: WarehouseDateField.formatIsoDate(now),
    );
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final initialDate = dateCtrl.text;
    final initialId = selectedId;

    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () =>
          selectedId != initialId ||
          dateCtrl.text != initialDate ||
          amountCtrl.text.trim().isNotEmpty ||
          reasonCtrl.text.trim().isNotEmpty,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarehouseSheetHeader(
                    title: 'Record Advance (Upad)',
                    onClose: () => Navigator.of(sheetContext).maybePop(),
                  ),
                  const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: selectedId,
                        style: AppTypography.searchInput.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                        ),
                        items: employees
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(e.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: WarehouseDateField(controller: dateCtrl)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: amountCtrl,
                              style: AppTypography.searchInput,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                filled: true,
                                fillColor: AppColors.background,
                                isDense: true,
                                hintText: 'Amount (₹)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: reasonCtrl,
                        style: AppTypography.searchInput,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          hintText: 'Reason (optional)',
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
                              label: 'Save Upad',
                              onPressed: () {
                                bloc.add(
                                  AdvanceCreated(
                                    employeeId: selectedId,
                                    advanceDate: dateCtrl.text.trim(),
                                    amount: double.tryParse(
                                            amountCtrl.text.trim()) ??
                                        0,
                                    reason: reasonCtrl.text,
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

  Future<void> _openSettlementSheet(Employee emp) async {
    final bloc = context.read<EmployeesBloc>();
    final today = WarehouseDateField.formatIsoDate(DateTime.now());
    final summaryRes = await sl<EmployeesRepository>().getUnsettledSummary(
      employeeId: emp.id,
      upToDate: today,
    );
    if (!mounted) return;

    final summary = summaryRes.fold(
      onFailure: (_) => UnsettledSummary(
        unsettledHours: emp.unsettledHours,
        unsettledEarnings: emp.unsettledEarnings,
        carriedForwardBalance: emp.carriedForwardBalance,
        totalUpad: emp.unsettledUpad,
        netPayable: emp.netUnsettledDue,
      ),
      onSuccess: (s) => s,
    );

    final dateCtrl = TextEditingController(text: today);
    final deductCtrl = TextEditingController(
      text: summary.totalUpad.toStringAsFixed(0),
    );
    final netPaidCtrl = TextEditingController(
      text: (summary.unsettledEarnings +
              summary.carriedForwardBalance -
              summary.totalUpad)
          .clamp(0, double.infinity)
          .toStringAsFixed(0),
    );
    final remarksCtrl = TextEditingController();
    final initialDate = dateCtrl.text;
    final initialDeduct = deductCtrl.text;
    final initialNetPaid = netPaidCtrl.text;

    await showWarehouseBottomSheet<void>(
      context: context,
      hasUnsavedChanges: () =>
          dateCtrl.text != initialDate ||
          deductCtrl.text != initialDeduct ||
          netPaidCtrl.text != initialNetPaid ||
          remarksCtrl.text.trim().isNotEmpty,
      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WarehouseSheetHeader(
                title: 'Settle Salary · ${emp.name}',
                subtitle:
                    'Hours: ${summary.unsettledHours} · Wages: ₹${summary.unsettledEarnings.toStringAsFixed(0)} · Carry: ₹${summary.carriedForwardBalance.toStringAsFixed(0)} · Upad: ₹${summary.totalUpad.toStringAsFixed(0)}',
                onClose: () => Navigator.of(sheetContext).maybePop(),
              ),
              const SizedBox(height: 12),
                    WarehouseDateField(controller: dateCtrl),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: deductCtrl,
                            style: AppTypography.searchInput,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              labelText: 'Upad Deducted (₹)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: netPaidCtrl,
                            style: AppTypography.searchInput,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: AppColors.background,
                              isDense: true,
                              labelText: 'Net Paid (₹)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: remarksCtrl,
                      style: AppTypography.searchInput,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        isDense: true,
                        hintText: 'Remarks (optional)',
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
                            label: 'Create Slip',
                            onPressed: () {
                              bloc.add(
                                SettlementCreated(
                                  employeeId: emp.id,
                                  settlementDate: dateCtrl.text.trim(),
                                  endDate: dateCtrl.text.trim(),
                                  advanceDeducted: double.tryParse(
                                          deductCtrl.text.trim()) ??
                                      0,
                                  netPaid: double.tryParse(
                                          netPaidCtrl.text.trim()) ??
                                      0,
                                  remarks: remarksCtrl.text,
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
  }

  void _openEmployeeActions(Employee emp) {
    final bloc = context.read<EmployeesBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WarehouseSheetHeader(
              title: emp.name,
              subtitle:
                  '${emp.designation.isEmpty ? 'Staff' : emp.designation} · ₹${emp.hourlyRate}/hr · Net Due: ₹${emp.netUnsettledDue.toStringAsFixed(0)}',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            const SizedBox(height: 14),
                PrimaryActionButton(
                  label: 'Settle Salary',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openSettlementSheet(emp);
                  },
                ),
                const SizedBox(height: 8),
                SecondaryActionButton(
                  label: 'Statement PDF',
                  icon: LucideGlyph.fileText,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openPdf(
                      '/api/employees/${emp.id}/statement/pdf?mode=full',
                      'statement-${emp.name}.pdf',
                    );
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryActionButton(
                        label: 'Edit',
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _showEmployeeForm(existing: emp);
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
                            title: 'Delete ${emp.name}?',
                            subtitle: 'Removes employee & related records.',
                            confirmLabel: 'Delete',
                          );
                          if (ok && mounted) {
                            bloc.add(EmployeeDeleted(emp.id));
                          }
                        },
                      ),
                    ),
                  ],
                ),
          ],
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
      child: BlocConsumer<EmployeesBloc, EmployeesState>(
        listenWhen: (prev, curr) =>
            prev.bannerTick != curr.bannerTick ||
            prev.errorTick != curr.errorTick,
        listener: (context, state) {
          if (state.bannerTitle != null && state.bannerTick > 0) {
            showWarehouseSuccessBanner(
              context,
              title: state.bannerTitle!,
              subtitle: 'Payroll synced',
            );
          }
          if (state.errorMessage != null && state.errorTick > 0) {
            showWarehouseAlertBanner(
              context,
              title: 'Employees Alert',
              subtitle: state.errorMessage!,
            );
          }
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: AppColors.background,
            floatingActionButton: state.section == EmployeesSection.staff
                ? FloatingActionButton.extended(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    onPressed: () => _showEmployeeForm(),
                    icon: const AppLucideIcon(
                      LucideGlyph.plus,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      'Add Employee',
                      style: AppTypography.button.copyWith(color: Colors.white),
                    ),
                  )
                : (state.section == EmployeesSection.advances
                    ? FloatingActionButton.extended(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        onPressed: () => _showAdvanceForm(state.employees),
                        icon: const AppLucideIcon(
                          LucideGlyph.plus,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Add Upad',
                          style:
                              AppTypography.button.copyWith(color: Colors.white),
                        ),
                      )
                    : null),
            body: SafeArea(
              top: false,
              maintainBottomViewPadding: true,
              child: Column(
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
                                'Employees & payroll',
                                style: AppTypography.screenTitle,
                              ),
                              Text(
                                '${state.employees.length} staff · Attendance, Upad & Slips',
                                style: AppTypography.appBarSubtitle,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SegmentedFilterBar<EmployeesSection>(
                      selected: state.section,
                      onSelected: (s) => context
                          .read<EmployeesBloc>()
                          .add(EmployeesSectionChanged(s)),
                      items: const [
                        FilterSegmentItem(
                          value: EmployeesSection.staff,
                          label: 'Staff',
                        ),
                        FilterSegmentItem(
                          value: EmployeesSection.attendance,
                          label: 'Hours',
                        ),
                        FilterSegmentItem(
                          value: EmployeesSection.advances,
                          label: 'Upad',
                        ),
                        FilterSegmentItem(
                          value: EmployeesSection.slips,
                          label: 'Slips',
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async => context
                          .read<EmployeesBloc>()
                          .add(const EmployeesLoaded()),
                      child: state.loading && state.employees.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(16),
                              children: const [
                                WarehouseListSkeleton(showActionButton: false),
                              ],
                            )
                          : switch (state.section) {
                              EmployeesSection.staff =>
                                _buildStaffList(state),
                              EmployeesSection.attendance =>
                                _buildAttendanceList(state),
                              EmployeesSection.advances =>
                                _buildAdvancesList(state),
                              EmployeesSection.slips => _buildSlipsList(state),
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStaffList(EmployeesState state) {
    if (state.employees.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WarehouseEmptyCard(
            title: 'No employees yet',
            subtitle: 'Tap Add Employee to add staff.',
            actionLabel: 'Add Employee',
            onAction: () => _showEmployeeForm(),
          ),
        ],
      );
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      itemCount: state.employees.length,
      onReorderItem: (oldIndex, newIndex) {
        final ids = state.employees.map((e) => e.id).toList();
        final moved = ids.removeAt(oldIndex);
        ids.insert(newIndex, moved);
        context.read<EmployeesBloc>().add(EmployeesReordered(ids));
      },
      proxyDecorator: (child, index, animation) {
        return Material(
          color: Colors.transparent,
          elevation: 4,
          borderRadius: BorderRadius.circular(20),
          child: child,
        );
      },
      itemBuilder: (context, i) {
        final emp = state.employees[i];
        return Padding(
          key: ValueKey('emp-${emp.id}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            onTap: () => _openEmployeeActions(emp),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const AppLucideIcon(
                    LucideGlyph.user,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(emp.name, style: AppTypography.cardTitle),
                      Text(
                        '₹${emp.hourlyRate}/hr · ${emp.unsettledHours}h unsettled · Upad ₹${emp.unsettledUpad.toStringAsFixed(0)}',
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  label: 'Due ₹${emp.netUnsettledDue.toStringAsFixed(0)}',
                  tone: emp.netUnsettledDue > 0
                      ? StatusTone.warning
                      : StatusTone.neutral,
                ),
                const SizedBox(width: 6),
                ReorderableDragStartListener(
                  index: i,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttendanceList(EmployeesState state) {
    final dateCtrl = TextEditingController(text: state.attendanceDate);
    final rows = state.employees.map((e) {
      final existing = state.attendance.cast<DailyAttendanceRecord?>().firstWhere(
            (r) => r?.employeeId == e.id,
            orElse: () => null,
          );
      return DailyAttendanceRecord(
        employeeId: e.id,
        employeeName: e.name,
        hoursWorked: existing?.hoursWorked ?? 0.0,
        notes: existing?.notes ?? '',
        isSettled: existing?.isSettled ?? false,
      );
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        DateTime.tryParse(state.attendanceDate) ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && mounted) {
                    context.read<EmployeesBloc>().add(
                          AttendanceDateChanged(
                            WarehouseDateField.formatIsoDate(picked),
                          ),
                        );
                  }
                },
                child: AbsorbPointer(
                  child: WarehouseDateField(controller: dateCtrl),
                ),
              ),
            ),
            const SizedBox(width: 10),
            PrimaryActionButton(
              expanded: false,
              label: 'Save Hours',
              onPressed: () {
                final payload = rows
                    .where((r) => !r.isSettled)
                    .map((r) {
                      final ctrl = _hourCtrls[r.employeeId];
                      final h = double.tryParse(ctrl?.text.trim() ?? '') ??
                          r.hoursWorked;
                      return {
                        'employee_id': r.employeeId,
                        'hours_worked': h,
                        if (r.notes.isNotEmpty) 'notes': r.notes,
                      };
                    })
                    .toList();
                context.read<EmployeesBloc>().add(
                      AttendanceSavedBulk(
                        workDate: state.attendanceDate,
                        records: payload,
                      ),
                    );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final row in rows) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: WarehouseCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.employeeName, style: AppTypography.cardTitle),
                        if (row.isSettled)
                          Text(
                            'Settled / Locked',
                            style: AppTypography.meta
                                .copyWith(color: AppColors.success),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: TextField(
                      enabled: !row.isSettled,
                      controller: _hourCtrls.putIfAbsent(
                        row.employeeId,
                        () => TextEditingController(
                          text: row.hoursWorked > 0
                              ? row.hoursWorked.toString()
                              : '',
                        ),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: AppTypography.searchInput,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        isDense: true,
                        hintText: 'Hours',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAdvancesList(EmployeesState state) {
    if (state.advances.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WarehouseEmptyCard(
            title: 'No advances (Upad)',
            subtitle: 'Tap Add Upad to record an advance.',
            actionLabel: 'Add Upad',
            onAction: () => _showAdvanceForm(state.employees),
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      itemCount: state.advances.length,
      itemBuilder: (context, i) {
        final adv = state.advances[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        adv.employeeName.isEmpty
                            ? 'Employee #${adv.employeeId}'
                            : adv.employeeName,
                        style: AppTypography.cardTitle,
                      ),
                      Text(
                        '${adv.advanceDate}${adv.reason.isNotEmpty ? ' · ${adv.reason}' : ''}',
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${adv.amount.toStringAsFixed(0)}',
                      style: AppTypography.cardQuantity,
                    ),
                    StatusPill(
                      label: adv.advanceStatus,
                      tone: adv.advanceStatus == 'settled'
                          ? StatusTone.success
                          : (adv.advanceStatus == 'partial'
                              ? StatusTone.info
                              : StatusTone.warning),
                    ),
                  ],
                ),
                if (adv.advanceStatus == 'pending')
                  IconButton(
                    onPressed: () => context
                        .read<EmployeesBloc>()
                        .add(AdvanceDeleted(adv.id)),
                    icon: const AppLucideIcon(
                      LucideGlyph.x,
                      size: 16,
                      color: AppColors.critical,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSlipsList(EmployeesState state) {
    if (state.settlements.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          WarehouseEmptyCard(
            title: 'No salary slips yet',
            subtitle: 'Tap any employee in Staff to settle salary.',
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
      itemCount: state.settlements.length,
      itemBuilder: (context, i) {
        final slip = state.settlements[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slip.employeeName.isEmpty
                            ? 'Employee #${slip.employeeId}'
                            : slip.employeeName,
                        style: AppTypography.cardTitle,
                      ),
                      Text(
                        '${slip.settlementDate} · Paid ₹${slip.netPaid.toStringAsFixed(0)} · Deducted ₹${slip.advanceDeducted.toStringAsFixed(0)}',
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Salary Slip PDF',
                  onPressed: () => _openPdf(
                    '/api/employees/settlements/${slip.id}/pdf',
                    'salary-slip-${slip.id}.pdf',
                  ),
                  icon: const AppLucideIcon(
                    LucideGlyph.fileText,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  tooltip: 'Revert Slip',
                  onPressed: () => context
                      .read<EmployeesBloc>()
                      .add(SettlementDeleted(slip.id)),
                  icon: const AppLucideIcon(
                    LucideGlyph.x,
                    size: 16,
                    color: AppColors.critical,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
