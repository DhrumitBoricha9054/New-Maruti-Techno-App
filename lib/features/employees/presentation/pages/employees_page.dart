import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';

/// Mobile Staff Daily Attendance (`/api/employees`, `/api/employees/reorder`,
/// `/api/employees/attendance`, `/api/employees/attendance/bulk`).
class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Map<int, TextEditingController> _hourCtrls = {};
  final Map<int, TextEditingController> _noteCtrls = {};
  final Map<int, FocusNode> _hourFocusNodes = {};
  String _searchQuery = '';
  String _syncedAttendanceDate = '';
  String _syncedAttendanceSignature = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    for (final c in _hourCtrls.values) {
      c.dispose();
    }
    for (final c in _noteCtrls.values) {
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

  TextEditingController _noteCtrlFor(int employeeId, String notes) {
    return _noteCtrls.putIfAbsent(
      employeeId,
      () => TextEditingController(text: notes),
    );
  }

  FocusNode _focusNodeFor(int employeeId) {
    return _hourFocusNodes.putIfAbsent(employeeId, FocusNode.new);
  }

  static String _formatHoursValue(double h) {
    if (h == h.roundToDouble()) return h.toInt().toString();
    return h.toStringAsFixed(1);
  }

  double _currentHoursFor(DailyAttendanceRecord row) {
    final ctrl = _hourCtrls[row.employeeId];
    if (ctrl == null) return row.hoursWorked;
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return 0.0;
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed < 0) return 0.0;
    return parsed;
  }

  void _syncAttendanceControllers(EmployeesState state) {
    final dateChanged = _syncedAttendanceDate != state.attendanceDate;
    final signature = state.attendance
        .map((r) => '${r.employeeId}:${r.hoursWorked}:${r.notes}:${r.isSettled}')
        .join('|');
    final dataChanged = _syncedAttendanceSignature != signature;
    if (!dateChanged && !dataChanged) return;

    _syncedAttendanceDate = state.attendanceDate;
    _syncedAttendanceSignature = signature;

    final byEmp = {for (final r in state.attendance) r.employeeId: r};
    for (final emp in state.employees) {
      final rec = byEmp[emp.id];
      final hours = rec?.hoursWorked ?? 0.0;
      final formatted = hours > 0 ? _formatHoursValue(hours) : '';
      final hourCtrl = _hourCtrls[emp.id];
      if (hourCtrl == null) {
        _hourCtrls[emp.id] = TextEditingController(text: formatted);
      } else if (hourCtrl.text != formatted) {
        hourCtrl.text = formatted;
      }

      final notes = rec?.notes ?? '';
      final noteCtrl = _noteCtrls[emp.id];
      if (noteCtrl == null) {
        _noteCtrls[emp.id] = TextEditingController(text: notes);
      } else if (noteCtrl.text != notes) {
        noteCtrl.text = notes;
      }
    }
  }

  bool _matchesQuery(String query, List<String> fields) {
    if (query.isEmpty) return true;
    final lower = query.toLowerCase();
    return fields.any((f) => f.toLowerCase().contains(lower));
  }

  void _setSingleEmployeeHours(int employeeId, double hours) {
    final ctrl = _hourCtrlFor(employeeId, hours);
    final formatted = hours > 0 ? _formatHoursValue(hours) : '';
    setState(() {
      ctrl.text = formatted;
    });
  }

  void _setAllUnlockedHours(List<DailyAttendanceRecord> rows, double hours) {
    FocusScope.of(context).unfocus();
    final formatted = hours > 0 ? _formatHoursValue(hours) : '';
    setState(() {
      for (final row in rows) {
        if (row.isSettled) continue;
        final ctrl = _hourCtrlFor(row.employeeId, row.hoursWorked);
        ctrl.text = formatted;
      }
    });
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
          final h = _currentHoursFor(r);
          final note = _noteCtrlFor(r.employeeId, r.notes).text.trim();
          return <String, dynamic>{
            'employee_id': r.employeeId,
            'hours_worked': h,
            if (note.isNotEmpty) 'notes': note,
          };
        })
        .toList();
    context.read<EmployeesBloc>().add(
          AttendanceSavedBulk(
            workDate: state.attendanceDate,
            records: payload,
          ),
        );
  }

  void _onReorderEmployees(
    BuildContext context,
    EmployeesState state,
    List<DailyAttendanceRecord> rows,
    int oldIndex,
    int newIndex,
  ) {
    if (_searchQuery.isNotEmpty) return;
    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        oldIndex >= rows.length ||
        newIndex < 0 ||
        newIndex >= rows.length) {
      return;
    }
    final reorderedRows = List<DailyAttendanceRecord>.from(rows);
    final moved = reorderedRows.removeAt(oldIndex);
    reorderedRows.insert(newIndex, moved);

    final reorderedIds = reorderedRows.map((r) => r.employeeId).toList();
    final included = reorderedIds.toSet();
    for (final emp in state.employees) {
      if (!included.contains(emp.id)) {
        reorderedIds.add(emp.id);
      }
    }
    context.read<EmployeesBloc>().add(EmployeesReordered(reorderedIds));
  }

  List<DailyAttendanceRecord> _buildAttendanceRows(EmployeesState state) {
    final byEmp = {for (final r in state.attendance) r.employeeId: r};
    final rows = <DailyAttendanceRecord>[];
    for (final emp in state.employees) {
      final existing = byEmp[emp.id];
      if (!emp.isActive && existing == null) continue;
      rows.add(
        DailyAttendanceRecord(
          employeeId: emp.id,
          employeeName: emp.name,
          hoursWorked: existing?.hoursWorked ?? 0.0,
          notes: existing?.notes ?? '',
          isSettled: existing?.isSettled ?? false,
        ),
      );
    }
    return rows;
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
            }
            showWarehouseSuccessBanner(
              context,
              title: state.bannerTitle!,
              subtitle: 'Attendance synced',
            );
          }
          if (state.errorMessage != null && state.errorTick > 0) {
            showWarehouseAlertBanner(
              context,
              title: 'Attendance Alert',
              subtitle: state.errorMessage!,
            );
          }
        },
        builder: (context, state) {
          _syncAttendanceControllers(state);
          final allRows = _buildAttendanceRows(state);

          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              top: false,
              maintainBottomViewPadding: true,
              child: Column(
                children: [
                  WarehouseSubPageHeader(
                    title: 'Staff attendance',
                    subtitle: '${allRows.length} staff · Daily hours',
                    onOpenProfile: widget.onOpenProfile,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: WarehouseSearchBar(
                      controller: _searchCtrl,
                      hintText: 'Search staff for attendance...',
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
                          : _buildAttendanceList(state, allRows),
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

  Widget _buildAttendanceList(
    EmployeesState state,
    List<DailyAttendanceRecord> allRows,
  ) {
    final dateCtrl = TextEditingController(text: state.attendanceDate);
    final empById = {for (final e in state.employees) e.id: e};
    final rows = allRows
        .where(
          (r) => _matchesQuery(
            _searchQuery,
            [r.employeeName, empById[r.employeeId]?.designation ?? ''],
          ),
        )
        .toList();

    final presentCount = allRows.where((r) => _currentHoursFor(r) > 0).length;
    final totalHours =
        allRows.fold<double>(0.0, (sum, r) => sum + _currentHoursFor(r));
    final totalDayPay = allRows.fold<double>(0.0, (sum, r) {
      final rate = empById[r.employeeId]?.hourlyRate ?? 0.0;
      return sum + (_currentHoursFor(r) * rate);
    });
    final hasUnlocked = allRows.any((r) => !r.isSettled);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          sliver: SliverToBoxAdapter(
            child: WarehouseCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                        onPressed: hasUnlocked
                            ? () => _saveAllHours(context, state, allRows)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Text(
                          'Set All:',
                          style: AppTypography.meta.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _SetAllChip(
                          label: '8 hrs',
                          onTap: hasUnlocked
                              ? () => _setAllUnlockedHours(allRows, 8)
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _SetAllChip(
                          label: '9 hrs',
                          onTap: hasUnlocked
                              ? () => _setAllUnlockedHours(allRows, 9)
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _SetAllChip(
                          label: '10 hrs',
                          onTap: hasUnlocked
                              ? () => _setAllUnlockedHours(allRows, 10)
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _SetAllChip(
                          label: 'Clear (0)',
                          onTap: hasUnlocked
                              ? () => _setAllUnlockedHours(allRows, 0)
                              : null,
                        ),
                      ],
                    ),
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
                          label: 'Present',
                          value: '$presentCount / ${allRows.length}',
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: const Color(0xFFECEEF2),
                      ),
                      Expanded(
                        child: _HoursMetricTile(
                          label: 'Hours',
                          value: '${totalHours.toStringAsFixed(2)} hrs',
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: const Color(0xFFECEEF2),
                      ),
                      Expanded(
                        child: _HoursMetricTile(
                          label: 'Day Pay',
                          value: '₹${totalDayPay.toStringAsFixed(2)}',
                          color: AppColors.accentOrange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverToBoxAdapter(
              child: WarehouseEmptyCard(
                title: _searchQuery.isEmpty
                    ? 'No employees available'
                    : 'No matching employees',
                subtitle: _searchQuery.isEmpty
                    ? 'No active staff found for attendance.'
                    : 'Try searching a different name.',
                actionLabel: _searchQuery.isEmpty ? null : 'Clear search',
                onAction: _searchQuery.isEmpty
                    ? null
                    : () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverReorderableList(
              itemCount: rows.length,
              onReorderItem: (oldIndex, newIndex) =>
                  _onReorderEmployees(context, state, rows, oldIndex, newIndex),
              proxyDecorator: (child, index, animation) => Material(
                color: Colors.transparent,
                elevation: 6,
                borderRadius: BorderRadius.circular(22),
                shadowColor: const Color(0x22111827),
                child: child,
              ),
              itemBuilder: (context, i) {
                final row = rows[i];
                final emp = empById[row.employeeId];
                final rate = emp?.hourlyRate ?? 0.0;
                final currentHours = _currentHoursFor(row);
                final earnings = currentHours * rate;
                final hourCtrl = _hourCtrlFor(row.employeeId, row.hoursWorked);
                final noteCtrl = _noteCtrlFor(row.employeeId, row.notes);
                final focusNode = _focusNodeFor(row.employeeId);
                final canDrag = _searchQuery.isEmpty;

                return Material(
                  key: ValueKey('attendance-row-${row.employeeId}'),
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WarehouseCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (canDrag)
                              ReorderableDragStartListener(
                                index: i,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 20,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            Text(
                              '${i + 1}',
                              style: AppTypography.meta.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentOrange,
                              ),
                            ),
                            const SizedBox(width: 8),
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
                                  if (emp != null &&
                                      emp.designation.trim().isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      emp.designation,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.meta.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (row.isSettled)
                                        const StatusPill(
                                          label: 'Locked',
                                          tone: StatusTone.success,
                                        ),
                                      if (rate > 0)
                                        Text(
                                          '₹${rate.toStringAsFixed(2)}/hr',
                                          style: AppTypography.meta.copyWith(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      if (rate > 0)
                                        Text(
                                          '₹${earnings.toStringAsFixed(2)}',
                                          style: AppTypography.cardTitle.copyWith(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: currentHours > 0
                                                ? AppColors.accentOrange
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (row.isSettled)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successTint,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const AppLucideIcon(
                                      LucideGlyph.lock,
                                      size: 13,
                                      color: AppColors.success,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${_formatHoursValue(row.hoursWorked)} hrs',
                                      style: AppTypography.cardQuantity.copyWith(
                                        fontSize: 13.5,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              _HoursInputPill(
                                key: ValueKey('hours-input-${row.employeeId}'),
                                controller: hourCtrl,
                                focusNode: focusNode,
                                onChanged: (_) => setState(() {}),
                                onSubmitted: (_) =>
                                    FocusScope.of(context).unfocus(),
                              ),
                          ],
                        ),
                        if (!row.isSettled) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final preset in const [0, 4, 8, 9, 10]) ...[
                                _QuickHourChip(
                                  key: ValueKey(
                                    'quick-${row.employeeId}-${preset}h',
                                  ),
                                  label: '${preset}h',
                                  selected:
                                      (currentHours - preset).abs() < 0.01,
                                  onTap: () => _setSingleEmployeeHours(
                                    row.employeeId,
                                    preset.toDouble(),
                                  ),
                                ),
                                if (preset != 10) const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            key: ValueKey('note-input-${row.employeeId}'),
                            controller: noteCtrl,
                            style: AppTypography.searchInput.copyWith(
                              fontSize: 12.5,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFFF8F9FB),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              hintText: 'Optional note',
                              hintStyle: AppTypography.meta.copyWith(
                                fontSize: 12,
                                color: AppColors.textTertiary,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: AppColors.accentOrange,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SetAllChip extends StatelessWidget {
  const _SetAllChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            style: AppTypography.cardTitle.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: onTap == null
                  ? AppColors.textTertiary
                  : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickHourChip extends StatelessWidget {
  const _QuickHourChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? const Color(0xFF161B26) : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? const Color(0xFF161B26) : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.cardTitle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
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
            fontSize: 14,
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
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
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
      width: 92,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _focused ? AppColors.surface : const Color(0xFFF4F6F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _focused ? AppColors.accentOrange : AppColors.border,
          width: _focused ? 1.4 : 1.0,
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
              textAlign: TextAlign.left,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: AppTypography.cardQuantity.copyWith(
                fontSize: 13.5,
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
            'hrs',
            style: AppTypography.meta.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _focused ? AppColors.accentOrange : AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
