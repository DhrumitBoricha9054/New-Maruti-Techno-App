import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';

/// Employees, Daily Attendance, Advances (Upad), and Salary Slips & PDFs (`/api/employees`).
class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Map<int, TextEditingController> _hourCtrls = {};
  final Map<int, FocusNode> _hourFocusNodes = {};
  final Set<int> _editingEmployeeIds = {};
  String _searchQuery = '';
  String _syncedAttendanceDate = '';
  String _syncedAttendanceSignature = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    for (final c in _hourCtrls.values) {
      c.dispose();
    }
    for (final f in _hourFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  TextEditingController _hourCtrlFor(int employeeId, double hoursWorked) {
    return _hourCtrls.putIfAbsent(
      employeeId,
      () => TextEditingController(
        text: hoursWorked > 0 ? _formatHoursValue(hoursWorked) : '',
      ),
    );
  }

  FocusNode _focusNodeFor(int employeeId) {
    return _hourFocusNodes.putIfAbsent(employeeId, FocusNode.new);
  }

  static String _formatHoursValue(double h) {
    if (h == h.roundToDouble()) return h.toInt().toString();
    return h.toStringAsFixed(1);
  }

  void _syncAttendanceControllers(EmployeesState state) {
    final dateChanged = _syncedAttendanceDate != state.attendanceDate;
    final signature = state.attendance
        .map((r) => '${r.employeeId}:${r.hoursWorked}:${r.isSettled}')
        .join('|');
    final dataChanged = _syncedAttendanceSignature != signature;
    if (!dateChanged && !dataChanged) return;

    _syncedAttendanceDate = state.attendanceDate;
    _syncedAttendanceSignature = signature;

    if (dateChanged) {
      _editingEmployeeIds.clear();
    }

    final byEmp = {for (final r in state.attendance) r.employeeId: r};
    for (final emp in state.employees) {
      if (_editingEmployeeIds.contains(emp.id) && !dateChanged) continue;
      final hours = byEmp[emp.id]?.hoursWorked ?? 0.0;
      final formatted = hours > 0 ? _formatHoursValue(hours) : '';
      final ctrl = _hourCtrls[emp.id];
      if (ctrl == null) {
        _hourCtrls[emp.id] = TextEditingController(text: formatted);
      } else if (ctrl.text != formatted) {
        ctrl.text = formatted;
      }
    }
  }

  bool _matchesQuery(String query, List<String> fields) {
    if (query.isEmpty) return true;
    final lower = query.toLowerCase();
    return fields.any((f) => f.toLowerCase().contains(lower));
  }

  void _saveSingleEmployeeHours(
    BuildContext context,
    EmployeesState state,
    DailyAttendanceRecord row,
  ) {
    final ctrl = _hourCtrlFor(row.employeeId, row.hoursWorked);
    final parsed = double.tryParse(ctrl.text.trim()) ?? row.hoursWorked;
    final clamped = parsed < 0 ? 0.0 : parsed;
    FocusScope.of(context).unfocus();
    setState(() {
      _editingEmployeeIds.remove(row.employeeId);
    });
    context.read<EmployeesBloc>().add(
          AttendanceSavedBulk(
            workDate: state.attendanceDate,
            records: [
              {
                'employee_id': row.employeeId,
                'hours_worked': clamped,
                if (row.notes.isNotEmpty) 'notes': row.notes,
              },
            ],
          ),
        );
  }

  void _saveAllHours(
    BuildContext context,
    EmployeesState state,
    List<DailyAttendanceRecord> rows,
  ) {
    FocusScope.of(context).unfocus();
    final payload = rows
        .where((r) => !r.isSettled)
        .map((r) {
          final ctrl = _hourCtrls[r.employeeId];
          final text = ctrl?.text.trim() ?? '';
          final h = text.isEmpty
              ? r.hoursWorked
              : (double.tryParse(text) ?? r.hoursWorked);
          return {
            'employee_id': r.employeeId,
            'hours_worked': h < 0 ? 0.0 : h,
            if (r.notes.isNotEmpty) 'notes': r.notes,
          };
        })
        .toList();
    setState(() {
      _editingEmployeeIds.clear();
    });
    context.read<EmployeesBloc>().add(
          AttendanceSavedBulk(
            workDate: state.attendanceDate,
            records: payload,
          ),
        );
  }

  void _startEditingRow(int employeeId, double hoursWorked) {
    final ctrl = _hourCtrlFor(employeeId, hoursWorked);
    if (hoursWorked > 0 && ctrl.text.trim().isEmpty) {
      ctrl.text = _formatHoursValue(hoursWorked);
    }
    ctrl.selection = TextSelection(
      baseOffset: 0,
      extentOffset: ctrl.text.length,
    );
    setState(() {
      _editingEmployeeIds.add(employeeId);
    });
    final node = _focusNodeFor(employeeId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) node.requestFocus();
    });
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
                      WarehouseSearchableDropdown<int>(
                        value: selectedId,
                        hintText: 'Select Employee',
                        sheetTitle: 'Select Employee',
                        searchHint: 'Search employee...',
                        icon: LucideGlyph.users,
                        allowClear: false,
                        options: employees
                            .map(
                              (e) => SearchableDropdownOption<int>(
                                value: e.id,
                                label: e.name,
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
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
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
            if (state.bannerTitle!.startsWith('Attendance saved')) {
              FocusScope.of(context).unfocus();
              if (_editingEmployeeIds.isNotEmpty) {
                setState(() => _editingEmployeeIds.clear());
              }
            }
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
          _syncAttendanceControllers(state);
          final searchHint = switch (state.section) {
            EmployeesSection.staff => 'Search staff by name or phone...',
            EmployeesSection.attendance => 'Search employees for hours...',
            EmployeesSection.advances => 'Search Upad by name or reason...',
            EmployeesSection.slips => 'Search slips by employee name...',
          };

          return Scaffold(
            backgroundColor: AppColors.background,
            floatingActionButton: state.section == EmployeesSection.staff
                ? PrimaryActionButton(
                    expanded: false,
                    height: 50,
                    icon: LucideGlyph.plus,
                    label: 'Add Employee',
                    onPressed: () => _showEmployeeForm(),
                  )
                : (state.section == EmployeesSection.advances
                    ? PrimaryActionButton(
                        expanded: false,
                        height: 50,
                        icon: LucideGlyph.plus,
                        label: 'Add Upad',
                        onPressed: () => _showAdvanceForm(state.employees),
                      )
                    : null),
            body: SafeArea(
              top: false,
              maintainBottomViewPadding: true,
              child: Column(
                children: [
                  WarehouseSubPageHeader(
                    title: 'Employees & payroll',
                    subtitle:
                        '${state.employees.length} staff · Attendance, Upad & Slips',
                    onOpenProfile: widget.onOpenProfile,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SegmentedFilterBar<EmployeesSection>(
                      selected: state.section,
                      onSelected: (s) {
                        FocusScope.of(context).unfocus();
                        context
                            .read<EmployeesBloc>()
                            .add(EmployeesSectionChanged(s));
                      },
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: WarehouseSearchBar(
                      controller: _searchCtrl,
                      hintText: searchHint,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim()),
                      onClear: () => setState(() => _searchQuery = ''),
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
    final filtered = state.employees
        .where(
          (e) => _matchesQuery(_searchQuery, [e.name, e.phone, e.designation]),
        )
        .toList();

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
    if (filtered.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WarehouseEmptyCard(
            title: 'No matching employees',
            subtitle: 'Try another name or phone number.',
            actionLabel: 'Clear search',
            onAction: () {
              _searchCtrl.clear();
              setState(() => _searchQuery = '');
            },
          ),
        ],
      );
    }
    final canReorder = _searchQuery.isEmpty;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: filtered.length,
      onReorderItem: (oldIndex, newIndex) {
        if (!canReorder) return;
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
        final emp = filtered[i];
        return Padding(
          key: ValueKey('emp-${emp.id}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            onTap: () => _openEmployeeActions(emp),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _EmployeeAvatar(name: emp.name, id: emp.id),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        emp.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${emp.hourlyRate}/hr · ${emp.unsettledHours}h unsettled · Upad ₹${emp.unsettledUpad.toStringAsFixed(0)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: 'Due ₹${emp.netUnsettledDue.toStringAsFixed(0)}',
                  tone: emp.netUnsettledDue > 0
                      ? StatusTone.warning
                      : StatusTone.neutral,
                ),
                if (canReorder) ...[
                  const SizedBox(width: 4),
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttendanceList(EmployeesState state) {
    final dateCtrl = TextEditingController(text: state.attendanceDate);
    final allRows = state.employees.map((e) {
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

    final rows = allRows
        .where((r) => _matchesQuery(_searchQuery, [r.employeeName]))
        .toList();

    final recordedCount = allRows.where((r) => r.hoursWorked > 0).length;
    final lockedCount = allRows.where((r) => r.isSettled).length;
    final totalHours =
        allRows.fold<double>(0.0, (sum, r) => sum + r.hoursWorked);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        WarehouseCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        FocusScope.of(context).unfocus();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              DateTime.tryParse(state.attendanceDate) ??
                                  DateTime.now(),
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
                    height: 46,
                    label: 'Save Hours',
                    onPressed: allRows.any((r) => !r.isSettled)
                        ? () => _saveAllHours(context, state, allRows)
                        : null,
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F3F6),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _HoursMetricTile(
                      label: 'Recorded',
                      value: '$recordedCount / ${allRows.length}',
                      color: AppColors.accentOrange,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: const Color(0xFFECEEF2),
                  ),
                  Expanded(
                    child: _HoursMetricTile(
                      label: 'Total Hours',
                      value: '${_formatHoursValue(totalHours)}h',
                      color: AppColors.info,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color: const Color(0xFFECEEF2),
                  ),
                  Expanded(
                    child: _HoursMetricTile(
                      label: 'Locked',
                      value: '$lockedCount',
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          WarehouseEmptyCard(
            title: _searchQuery.isEmpty
                ? 'No employees available'
                : 'No matching employees',
            subtitle: _searchQuery.isEmpty
                ? 'Add employees in Staff to log daily hours.'
                : 'Try searching a different name.',
            actionLabel: _searchQuery.isEmpty ? null : 'Clear search',
            onAction: _searchQuery.isEmpty
                ? null
                : () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
          )
        else
          for (final row in rows) ...[
            Builder(
              builder: (_) {
                final hasSaved = row.hoursWorked > 0;
                final isEditing =
                    !row.isSettled && _editingEmployeeIds.contains(row.employeeId);
                final showReadOnly = row.isSettled || (hasSaved && !isEditing);
                final emp = state.employees.cast<Employee?>().firstWhere(
                      (e) => e?.id == row.employeeId,
                      orElse: () => null,
                    );
                final ctrl = _hourCtrlFor(row.employeeId, row.hoursWorked);
                final focusNode = _focusNodeFor(row.employeeId);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: WarehouseCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        _EmployeeAvatar(
                          name: row.employeeName,
                          id: row.employeeId,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.employeeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.cardTitle.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (row.isSettled)
                                    const StatusPill(
                                      label: 'Locked',
                                      tone: StatusTone.success,
                                    )
                                  else if (hasSaved && !isEditing)
                                    const StatusPill(
                                      label: 'Saved',
                                      tone: StatusTone.success,
                                    )
                                  else if (isEditing)
                                    const StatusPill(
                                      label: 'Editing',
                                      tone: StatusTone.info,
                                    )
                                  else
                                    const StatusPill(
                                      label: 'Pending',
                                      tone: StatusTone.neutral,
                                    ),
                                  if (emp != null && emp.hourlyRate > 0)
                                    Text(
                                      '₹${emp.hourlyRate}/hr',
                                      style: AppTypography.meta.copyWith(
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (showReadOnly) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: row.isSettled
                                  ? AppColors.successTint
                                  : const Color(0xFFF4F6F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (row.isSettled) ...[
                                  const AppLucideIcon(
                                    LucideGlyph.lock,
                                    size: 13,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Text(
                                  '${_formatHoursValue(row.hoursWorked)} h',
                                  style: AppTypography.cardQuantity.copyWith(
                                    fontSize: 14,
                                    color: row.isSettled
                                        ? AppColors.success
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!row.isSettled) ...[
                            const SizedBox(width: 8),
                            Tooltip(
                              message: 'Edit hours',
                              child: Material(
                                color: AppColors.primaryTint,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: ValueKey('edit-hours-${row.employeeId}'),
                                  customBorder: const CircleBorder(),
                                  onTap: () => _startEditingRow(
                                    row.employeeId,
                                    row.hoursWorked,
                                  ),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.edit_rounded,
                                      size: 17,
                                      color: AppColors.accentOrange,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ] else ...[
                          _HoursInputPill(
                            key: ValueKey('hours-input-${row.employeeId}'),
                            controller: ctrl,
                            focusNode: focusNode,
                            onSubmitted: (_) =>
                                _saveSingleEmployeeHours(context, state, row),
                          ),
                          if (isEditing) ...[
                            const SizedBox(width: 8),
                            Tooltip(
                              message: 'Save hours',
                              child: Material(
                                color: AppColors.accentOrange,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: ValueKey('save-hours-${row.employeeId}'),
                                  customBorder: const CircleBorder(),
                                  onTap: () => _saveSingleEmployeeHours(
                                    context,
                                    state,
                                    row,
                                  ),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: AppLucideIcon(
                                      LucideGlyph.check,
                                      size: 18,
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }

  Widget _buildAdvancesList(EmployeesState state) {
    final filtered = state.advances
        .where(
          (adv) => _matchesQuery(
            _searchQuery,
            [
              adv.employeeName,
              adv.reason,
              formatDisplayDate(adv.advanceDate),
              adv.advanceStatus,
            ],
          ),
        )
        .toList();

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
    if (filtered.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WarehouseEmptyCard(
            title: 'No matching Upad records',
            subtitle: 'Try searching another employee or reason.',
            actionLabel: 'Clear search',
            onAction: () {
              _searchCtrl.clear();
              setState(() => _searchQuery = '');
            },
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        final adv = filtered[i];
        final displayName = adv.employeeName.isEmpty
            ? 'Employee #${adv.employeeId}'
            : adv.employeeName;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _EmployeeAvatar(name: displayName, id: adv.employeeId),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDisplayDate(adv.advanceDate)}${adv.reason.isNotEmpty ? ' · ${adv.reason}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${adv.amount.toStringAsFixed(0)}',
                      style: AppTypography.cardQuantity,
                    ),
                    const SizedBox(height: 3),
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
                if (adv.advanceStatus == 'pending') ...[
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.criticalTint,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => context
                          .read<EmployeesBloc>()
                          .add(AdvanceDeleted(adv.id)),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Center(
                          child: AppLucideIcon(
                            LucideGlyph.x,
                            size: 15,
                            color: AppColors.critical,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSlipsList(EmployeesState state) {
    final filtered = state.settlements
        .where(
          (s) => _matchesQuery(
            _searchQuery,
            [s.employeeName, formatDisplayDate(s.settlementDate)],
          ),
        )
        .toList();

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
    if (filtered.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WarehouseEmptyCard(
            title: 'No matching salary slips',
            subtitle: 'Try searching another employee name.',
            actionLabel: 'Clear search',
            onAction: () {
              _searchCtrl.clear();
              setState(() => _searchQuery = '');
            },
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        final slip = filtered[i];
        final displayName = slip.employeeName.isEmpty
            ? 'Employee #${slip.employeeId}'
            : slip.employeeName;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WarehouseCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _EmployeeAvatar(name: displayName, id: slip.employeeId),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDisplayDate(slip.settlementDate)} · Paid ₹${slip.netPaid.toStringAsFixed(0)} · Deducted ₹${slip.advanceDeducted.toStringAsFixed(0)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: AppColors.primaryTint,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _openPdf(
                      '/api/employees/settlements/${slip.id}/pdf',
                      'salary-slip-${slip.id}.pdf',
                    ),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Center(
                        child: AppLucideIcon(
                          LucideGlyph.fileText,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: AppColors.criticalTint,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => context
                        .read<EmployeesBloc>()
                        .add(SettlementDeleted(slip.id)),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Center(
                        child: AppLucideIcon(
                          LucideGlyph.x,
                          size: 15,
                          color: AppColors.critical,
                        ),
                      ),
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
}

class _EmployeeAvatar extends StatelessWidget {
  const _EmployeeAvatar({
    required this.name,
    required this.id,
  });

  final String name;
  final int id;

  static const _palettes = <(Color bg, Color fg)>[
    (Color(0xFFFFEDE3), Color(0xFFC2410C)), // orange
    (Color(0xFFE0F2FE), Color(0xFF0369A1)), // sky blue
    (Color(0xFFDCFCE7), Color(0xFF15803D)), // emerald
    (Color(0xFFF3E8FF), Color(0xFF7C3AED)), // violet
    (Color(0xFFFEF3C7), Color(0xFFB45309)), // amber
    (Color(0xFFFCE7F3), Color(0xFFBE185D)), // rose
  ];

  String _initials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _palettes[id.abs() % _palettes.length];
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: fg.withValues(alpha: 0.14),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        style: AppTypography.cardTitle.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _HoursMetricTile extends StatelessWidget {
  const _HoursMetricTile({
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.cardQuantity.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta.copyWith(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _HoursInputPill extends StatefulWidget {
  const _HoursInputPill({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;

  @override
  State<_HoursInputPill> createState() => _HoursInputPillState();
}

class _HoursInputPillState extends State<_HoursInputPill> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focused = widget.focusNode.hasFocus;
    widget.focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted && _focused != widget.focusNode.hasFocus) {
      setState(() => _focused = widget.focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: 82,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _focused ? AppColors.surface : const Color(0xFFF4F6F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focused ? AppColors.accentOrange : Colors.transparent,
          width: 1.4,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: AppColors.accentOrange.withValues(alpha: 0.14),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              textAlign: TextAlign.center,
              onSubmitted: widget.onSubmitted,
              style: AppTypography.cardQuantity.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                hintText: '0',
                hintStyle: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textTertiary,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          Text(
            'h',
            style: AppTypography.meta.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _focused ? AppColors.accentOrange : AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
