import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';

abstract interface class EmployeesRepository {
  Future<Result<List<Employee>>> getEmployees({bool includeInactive = false});

  Future<Result<Employee>> createEmployee({
    required String name,
    String phone = '',
    double hourlyRate = 0.0,
    String designation = '',
    String notes = '',
  });

  Future<Result<Employee>> updateEmployee({
    required int id,
    String? name,
    String? phone,
    double? hourlyRate,
    String? designation,
    String? notes,
    bool? isActive,
  });

  Future<Result<void>> deleteEmployee(int id);

  Future<Result<void>> reorderEmployees(List<int> orderedIds);

  Future<Result<List<DailyAttendanceRecord>>> getAttendance(String date);

  Future<Result<void>> saveBulkAttendance({
    required String workDate,
    required List<Map<String, dynamic>> records,
  });

  Future<Result<List<EmployeeAdvance>>> getAdvances({int? employeeId});

  Future<Result<EmployeeAdvance>> createAdvance({
    required int employeeId,
    required String advanceDate,
    required double amount,
    String reason = '',
  });

  Future<Result<void>> deleteAdvance(int id);

  Future<Result<UnsettledSummary>> getUnsettledSummary({
    required int employeeId,
    required String upToDate,
  });

  Future<Result<List<SalarySettlement>>> getSettlements({int? employeeId});

  Future<Result<SalarySettlement>> createSettlement({
    required int employeeId,
    required String settlementDate,
    required String endDate,
    required double advanceDeducted,
    required double netPaid,
    String remarks = '',
  });

  Future<Result<void>> deleteSettlement(int id);
}
