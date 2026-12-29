import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';

enum EmployeesSection { staff, attendance, advances, slips }

sealed class EmployeesEvent extends Equatable {
  const EmployeesEvent();

  @override
  List<Object?> get props => const [];
}

final class EmployeesLoaded extends EmployeesEvent {
  const EmployeesLoaded([this.attendanceDate]);
  final String? attendanceDate;

  @override
  List<Object?> get props => [attendanceDate];
}

final class EmployeesSectionChanged extends EmployeesEvent {
  const EmployeesSectionChanged(this.section);
  final EmployeesSection section;

  @override
  List<Object?> get props => [section];
}

final class AttendanceDateChanged extends EmployeesEvent {
  const AttendanceDateChanged(this.date);
  final String date;

  @override
  List<Object?> get props => [date];
}

final class EmployeeCreated extends EmployeesEvent {
  const EmployeeCreated({
    required this.name,
    this.phone = '',
    this.hourlyRate = 0.0,
    this.designation = '',
    this.notes = '',
  });

  final String name;
  final String phone;
  final double hourlyRate;
  final String designation;
  final String notes;

  @override
  List<Object?> get props => [name, phone, hourlyRate, designation, notes];
}

final class EmployeeUpdated extends EmployeesEvent {
  const EmployeeUpdated({
    required this.id,
    this.name,
    this.phone,
    this.hourlyRate,
    this.designation,
    this.notes,
    this.isActive,
  });

  final int id;
  final String? name;
  final String? phone;
  final double? hourlyRate;
  final String? designation;
  final String? notes;
  final bool? isActive;

  @override
  List<Object?> get props =>
      [id, name, phone, hourlyRate, designation, notes, isActive];
}

final class EmployeeDeleted extends EmployeesEvent {
  const EmployeeDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

final class EmployeesReordered extends EmployeesEvent {
  const EmployeesReordered(this.orderedIds);
  final List<int> orderedIds;

  @override
  List<Object?> get props => [orderedIds];
}

final class AttendanceSavedBulk extends EmployeesEvent {
  const AttendanceSavedBulk({
    required this.workDate,
    required this.records,
  });

  final String workDate;
  final List<Map<String, dynamic>> records;

  @override
  List<Object?> get props => [workDate, records];
}

final class AdvanceCreated extends EmployeesEvent {
  const AdvanceCreated({
    required this.employeeId,
    required this.advanceDate,
    required this.amount,
    this.reason = '',
  });

  final int employeeId;
  final String advanceDate;
  final double amount;
  final String reason;

  @override
  List<Object?> get props => [employeeId, advanceDate, amount, reason];
}

final class AdvanceDeleted extends EmployeesEvent {
  const AdvanceDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

final class SettlementCreated extends EmployeesEvent {
  const SettlementCreated({
    required this.employeeId,
    required this.settlementDate,
    required this.endDate,
    required this.advanceDeducted,
    required this.netPaid,
    this.remarks = '',
  });

  final int employeeId;
  final String settlementDate;
  final String endDate;
  final double advanceDeducted;
  final double netPaid;
  final String remarks;

  @override
  List<Object?> get props => [
        employeeId,
        settlementDate,
        endDate,
        advanceDeducted,
        netPaid,
        remarks,
      ];
}

final class SettlementDeleted extends EmployeesEvent {
  const SettlementDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

class EmployeesState extends Equatable {
  const EmployeesState({
    this.loading = false,
    this.section = EmployeesSection.staff,
    this.attendanceDate = '',
    this.employees = const [],
    this.attendance = const [],
    this.advances = const [],
    this.settlements = const [],
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final bool loading;
  final EmployeesSection section;
  final String attendanceDate;
  final List<Employee> employees;
  final List<DailyAttendanceRecord> attendance;
  final List<EmployeeAdvance> advances;
  final List<SalarySettlement> settlements;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  EmployeesState copyWith({
    bool? loading,
    EmployeesSection? section,
    String? attendanceDate,
    List<Employee>? employees,
    List<DailyAttendanceRecord>? attendance,
    List<EmployeeAdvance>? advances,
    List<SalarySettlement>? settlements,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return EmployeesState(
      loading: loading ?? this.loading,
      section: section ?? this.section,
      attendanceDate: attendanceDate ?? this.attendanceDate,
      employees: employees ?? this.employees,
      attendance: attendance ?? this.attendance,
      advances: advances ?? this.advances,
      settlements: settlements ?? this.settlements,
      bannerTitle: bannerTitle ?? this.bannerTitle,
      bannerTick: bannerTick ?? this.bannerTick,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorTick: errorTick ?? this.errorTick,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        section,
        attendanceDate,
        employees,
        attendance,
        advances,
        settlements,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class EmployeesBloc extends Bloc<EmployeesEvent, EmployeesState> {
  EmployeesBloc({
    required this._repo,
    required this._soundService,
  }) : super(EmployeesState(attendanceDate: _todayIso())) {
    on<EmployeesLoaded>(_onLoaded);
    on<EmployeesSectionChanged>(_onSectionChanged);
    on<AttendanceDateChanged>(_onAttendanceDateChanged);
    on<EmployeeCreated>(_onCreated);
    on<EmployeeUpdated>(_onUpdated);
    on<EmployeeDeleted>(_onDeleted);
    on<EmployeesReordered>(_onReordered);
    on<AttendanceSavedBulk>(_onAttendanceSaved);
    on<AdvanceCreated>(_onAdvanceCreated);
    on<AdvanceDeleted>(_onAdvanceDeleted);
    on<SettlementCreated>(_onSettlementCreated);
    on<SettlementDeleted>(_onSettlementDeleted);
  }

  final EmployeesRepository _repo;
  final SoundEffectService _soundService;

  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _onLoaded(
    EmployeesLoaded event,
    Emitter<EmployeesState> emit,
  ) async {
    final date = event.attendanceDate ?? state.attendanceDate;
    emit(state.copyWith(loading: true, attendanceDate: date, clearError: true));

    final empRes = await _repo.getEmployees(includeInactive: true);
    final attRes = await _repo.getAttendance(date);
    final advRes = await _repo.getAdvances();
    final slipRes = await _repo.getSettlements();

    emit(
      state.copyWith(
        loading: false,
        employees: empRes.fold(onFailure: (_) => state.employees, onSuccess: (v) => v),
        attendance: attRes.fold(onFailure: (_) => state.attendance, onSuccess: (v) => v),
        advances: advRes.fold(onFailure: (_) => state.advances, onSuccess: (v) => v),
        settlements: slipRes.fold(onFailure: (_) => state.settlements, onSuccess: (v) => v),
        errorMessage: empRes.fold(onFailure: (f) => f.message, onSuccess: (_) => null),
        errorTick: empRes.isFailure ? state.errorTick + 1 : state.errorTick,
      ),
    );
  }

  void _onSectionChanged(
    EmployeesSectionChanged event,
    Emitter<EmployeesState> emit,
  ) {
    emit(state.copyWith(section: event.section));
  }

  Future<void> _onAttendanceDateChanged(
    AttendanceDateChanged event,
    Emitter<EmployeesState> emit,
  ) async {
    emit(state.copyWith(attendanceDate: event.date));
    final res = await _repo.getAttendance(event.date);
    res.fold(
      onFailure: (f) => emit(
        state.copyWith(errorMessage: f.message, errorTick: state.errorTick + 1),
      ),
      onSuccess: (records) => emit(state.copyWith(attendance: records)),
    );
  }

  Future<void> _onCreated(
    EmployeeCreated event,
    Emitter<EmployeesState> emit,
  ) async {
    if (event.name.trim().isEmpty) {
      await _soundService.play(WarehouseSound.error);
      emit(state.copyWith(
        errorMessage: 'Employee name is required.',
        errorTick: state.errorTick + 1,
      ));
      return;
    }
    final res = await _repo.createEmployee(
      name: event.name.trim(),
      phone: event.phone.trim(),
      hourlyRate: event.hourlyRate,
      designation: event.designation.trim(),
      notes: event.notes.trim(),
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (emp) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(state.copyWith(
          bannerTitle: '${emp.name} added',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onUpdated(
    EmployeeUpdated event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.updateEmployee(
      id: event.id,
      name: event.name,
      phone: event.phone,
      hourlyRate: event.hourlyRate,
      designation: event.designation,
      notes: event.notes,
      isActive: event.isActive,
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (emp) async {
        await _soundService.play(WarehouseSound.qcVerified);
        emit(state.copyWith(
          bannerTitle: '${emp.name} updated',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onDeleted(
    EmployeeDeleted event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.deleteEmployee(event.id);
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(state.copyWith(
          bannerTitle: 'Employee deleted',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onReordered(
    EmployeesReordered event,
    Emitter<EmployeesState> emit,
  ) async {
    final prev = state.employees;
    final byId = {for (final e in prev) e.id: e};
    final reordered = [
      for (final id in event.orderedIds)
        if (byId.containsKey(id)) byId[id]!,
    ];
    emit(state.copyWith(employees: reordered));
    final res = await _repo.reorderEmployees(event.orderedIds);
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            employees: prev,
            errorMessage: f.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
      },
    );
  }

  Future<void> _onAttendanceSaved(
    AttendanceSavedBulk event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.saveBulkAttendance(
      workDate: event.workDate,
      records: event.records,
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.qcVerified);
        emit(state.copyWith(
          bannerTitle: 'Attendance saved (${formatDisplayDate(event.workDate)})',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onAdvanceCreated(
    AdvanceCreated event,
    Emitter<EmployeesState> emit,
  ) async {
    if (event.amount <= 0) {
      await _soundService.play(WarehouseSound.error);
      emit(state.copyWith(
        errorMessage: 'Advance amount must be greater than zero.',
        errorTick: state.errorTick + 1,
      ));
      return;
    }
    final res = await _repo.createAdvance(
      employeeId: event.employeeId,
      advanceDate: event.advanceDate,
      amount: event.amount,
      reason: event.reason.trim(),
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(state.copyWith(
          bannerTitle: 'Upad recorded',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onAdvanceDeleted(
    AdvanceDeleted event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.deleteAdvance(event.id);
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(state.copyWith(
          bannerTitle: 'Upad deleted',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onSettlementCreated(
    SettlementCreated event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.createSettlement(
      employeeId: event.employeeId,
      settlementDate: event.settlementDate,
      endDate: event.endDate,
      advanceDeducted: event.advanceDeducted,
      netPaid: event.netPaid,
      remarks: event.remarks.trim(),
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.qcVerified);
        emit(state.copyWith(
          bannerTitle: 'Salary slip created',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }

  Future<void> _onSettlementDeleted(
    SettlementDeleted event,
    Emitter<EmployeesState> emit,
  ) async {
    final res = await _repo.deleteSettlement(event.id);
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(state.copyWith(
          errorMessage: f.message,
          errorTick: state.errorTick + 1,
        ));
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(state.copyWith(
          bannerTitle: 'Salary slip reverted',
          bannerTick: state.bannerTick + 1,
        ));
        add(const EmployeesLoaded());
      },
    );
  }
}
