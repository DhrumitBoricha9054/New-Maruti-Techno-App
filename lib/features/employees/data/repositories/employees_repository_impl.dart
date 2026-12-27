import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/employees/data/datasources/employees_remote_data_source.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';

class EmployeesRepositoryImpl implements EmployeesRepository {
  const EmployeesRepositoryImpl(this._remote);

  final EmployeesRemoteDataSource _remote;

  @override
  Future<Result<List<Employee>>> getEmployees({
    bool includeInactive = false,
  }) async {
    try {
      return Success(
        await _remote.getEmployees(includeInactive: includeInactive),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<Employee>> createEmployee({
    required String name,
    String phone = '',
    double hourlyRate = 0.0,
    String designation = '',
    String notes = '',
  }) async {
    try {
      return Success(
        await _remote.createEmployee(
          name: name,
          phone: phone,
          hourlyRate: hourlyRate,
          designation: designation,
          notes: notes,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<Employee>> updateEmployee({
    required int id,
    String? name,
    String? phone,
    double? hourlyRate,
    String? designation,
    String? notes,
    bool? isActive,
  }) async {
    try {
      return Success(
        await _remote.updateEmployee(
          id: id,
          name: name,
          phone: phone,
          hourlyRate: hourlyRate,
          designation: designation,
          notes: notes,
          isActive: isActive,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteEmployee(int id) async {
    try {
      await _remote.deleteEmployee(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> reorderEmployees(List<int> orderedIds) async {
    try {
      await _remote.reorderEmployees(orderedIds);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<DailyAttendanceRecord>>> getAttendance(String date) async {
    try {
      return Success(await _remote.getAttendance(date));
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> saveBulkAttendance({
    required String workDate,
    required List<Map<String, dynamic>> records,
  }) async {
    try {
      await _remote.saveBulkAttendance(workDate: workDate, records: records);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<EmployeeAdvance>>> getAdvances({int? employeeId}) async {
    try {
      return Success(await _remote.getAdvances(employeeId: employeeId));
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<EmployeeAdvance>> createAdvance({
    required int employeeId,
    required String advanceDate,
    required double amount,
    String reason = '',
  }) async {
    try {
      return Success(
        await _remote.createAdvance(
          employeeId: employeeId,
          advanceDate: advanceDate,
          amount: amount,
          reason: reason,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteAdvance(int id) async {
    try {
      await _remote.deleteAdvance(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<UnsettledSummary>> getUnsettledSummary({
    required int employeeId,
    required String upToDate,
  }) async {
    try {
      return Success(
        await _remote.getUnsettledSummary(
          employeeId: employeeId,
          upToDate: upToDate,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<SalarySettlement>>> getSettlements({
    int? employeeId,
  }) async {
    try {
      return Success(await _remote.getSettlements(employeeId: employeeId));
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<SalarySettlement>> createSettlement({
    required int employeeId,
    required String settlementDate,
    required String endDate,
    required double advanceDeducted,
    required double netPaid,
    String remarks = '',
  }) async {
    try {
      return Success(
        await _remote.createSettlement(
          employeeId: employeeId,
          settlementDate: settlementDate,
          endDate: endDate,
          advanceDeducted: advanceDeducted,
          netPaid: netPaid,
          remarks: remarks,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteSettlement(int id) async {
    try {
      await _remote.deleteSettlement(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
