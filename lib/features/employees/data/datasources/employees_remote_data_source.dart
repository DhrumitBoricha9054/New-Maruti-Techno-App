import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';

abstract interface class EmployeesRemoteDataSource {
  Future<List<Employee>> getEmployees({bool includeInactive = false});

  Future<Employee> createEmployee({
    required String name,
    String phone = '',
    double hourlyRate = 0.0,
    String designation = '',
    String notes = '',
  });

  Future<Employee> updateEmployee({
    required int id,
    String? name,
    String? phone,
    double? hourlyRate,
    String? designation,
    String? notes,
    bool? isActive,
  });

  Future<void> deleteEmployee(int id);

  Future<void> reorderEmployees(List<int> orderedIds);

  Future<List<DailyAttendanceRecord>> getAttendance(String date);

  Future<void> saveBulkAttendance({
    required String workDate,
    required List<Map<String, dynamic>> records,
  });

  Future<List<EmployeeAdvance>> getAdvances({int? employeeId});

  Future<EmployeeAdvance> createAdvance({
    required int employeeId,
    required String advanceDate,
    required double amount,
    String reason = '',
  });

  Future<void> deleteAdvance(int id);

  Future<UnsettledSummary> getUnsettledSummary({
    required int employeeId,
    required String upToDate,
  });

  Future<List<SalarySettlement>> getSettlements({int? employeeId});

  Future<SalarySettlement> createSettlement({
    required int employeeId,
    required String settlementDate,
    required String endDate,
    required double advanceDeducted,
    required double netPaid,
    String remarks = '',
  });

  Future<void> deleteSettlement(int id);
}

class EmployeesRemoteDataSourceImpl implements EmployeesRemoteDataSource {
  const EmployeesRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  static int _asInt(dynamic v) => v is int
      ? v
      : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) => v is double
      ? v
      : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);

  static bool _asBool(dynamic v, [bool fallback = true]) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v == 'true' || v == '1';
    return fallback;
  }

  Employee _parseEmployee(Map<String, dynamic> j) {
    return Employee(
      id: _asInt(j['id']),
      name: (j['name'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      hourlyRate: _asDouble(j['hourly_rate'] ?? j['hourlyRate']),
      designation: (j['designation'] ?? '').toString(),
      notes: (j['notes'] ?? '').toString(),
      isActive: _asBool(j['is_active'] ?? j['isActive'], true),
      unsettledHours: _asDouble(j['unsettled_hours']),
      unsettledEarnings: _asDouble(j['unsettled_earnings']),
      carriedForwardBalance: _asDouble(j['carried_forward_balance']),
      unsettledUpad: _asDouble(j['unsettled_upad']),
      netUnsettledDue: _asDouble(j['net_unsettled_due']),
    );
  }

  @override
  Future<List<Employee>> getEmployees({bool includeInactive = false}) async {
    final json = await _apiClient.get(
      '/api/employees',
      queryParameters: {'includeInactive': includeInactive.toString()},
    );
    final raw = (json['employees'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => _parseEmployee(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<Employee> createEmployee({
    required String name,
    String phone = '',
    double hourlyRate = 0.0,
    String designation = '',
    String notes = '',
  }) async {
    final json = await _apiClient.post(
      '/api/employees',
      data: {
        'name': name,
        if (phone.isNotEmpty) 'phone': phone,
        'hourly_rate': hourlyRate,
        if (designation.isNotEmpty) 'designation': designation,
        if (notes.isNotEmpty) 'notes': notes,
      },
    );
    final map = (json['employee'] as Map?) ?? json;
    return _parseEmployee(Map<String, dynamic>.from(map));
  }

  @override
  Future<Employee> updateEmployee({
    required int id,
    String? name,
    String? phone,
    double? hourlyRate,
    String? designation,
    String? notes,
    bool? isActive,
  }) async {
    final json = await _apiClient.put(
      '/api/employees/$id',
      data: {
        'name': ?name,
        'phone': ?phone,
        'hourly_rate': ?hourlyRate,
        'designation': ?designation,
        'notes': ?notes,
        'is_active': ?isActive,
      },
    );
    final map = (json['employee'] as Map?) ?? json;
    return _parseEmployee(Map<String, dynamic>.from(map));
  }

  @override
  Future<void> deleteEmployee(int id) async {
    await _apiClient.delete('/api/employees/$id');
  }

  @override
  Future<void> reorderEmployees(List<int> orderedIds) async {
    await _apiClient.put(
      '/api/employees/reorder',
      data: {'orderedIds': orderedIds},
    );
  }

  @override
  Future<List<DailyAttendanceRecord>> getAttendance(String date) async {
    final json = await _apiClient.get(
      '/api/employees/attendance',
      queryParameters: {'date': date},
    );
    final raw = (json['records'] as List?) ??
        (json['attendance'] as List?) ??
        const [];
    return raw.whereType<Map>().map((row) {
      final j = Map<String, dynamic>.from(row);
      return DailyAttendanceRecord(
        employeeId: _asInt(j['employee_id'] ?? j['id']),
        employeeName: (j['employee_name'] ?? j['name'] ?? '').toString(),
        hoursWorked: _asDouble(j['hours_worked']),
        notes: (j['notes'] ?? '').toString(),
        isSettled: _asBool(j['is_settled'], false),
      );
    }).toList();
  }

  @override
  Future<void> saveBulkAttendance({
    required String workDate,
    required List<Map<String, dynamic>> records,
  }) async {
    await _apiClient.post(
      '/api/employees/attendance/bulk',
      data: {'work_date': workDate, 'records': records},
    );
  }

  @override
  Future<List<EmployeeAdvance>> getAdvances({int? employeeId}) async {
    final json = await _apiClient.get(
      '/api/employees/advances',
      queryParameters: employeeId != null ? {'employee_id': employeeId} : null,
    );
    final raw = (json['advances'] as List?) ?? const [];
    return raw.whereType<Map>().map((row) {
      final j = Map<String, dynamic>.from(row);
      return EmployeeAdvance(
        id: _asInt(j['id']),
        employeeId: _asInt(j['employee_id']),
        employeeName: (j['employee_name'] ?? '').toString(),
        advanceDate: (j['advance_date'] ?? '').toString(),
        amount: _asDouble(j['amount']),
        remainingAmount: _asDouble(j['remaining_amount'] ?? j['amount']),
        reason: (j['reason'] ?? '').toString(),
        advanceStatus: (j['advance_status'] ?? 'pending').toString(),
      );
    }).toList();
  }

  @override
  Future<EmployeeAdvance> createAdvance({
    required int employeeId,
    required String advanceDate,
    required double amount,
    String reason = '',
  }) async {
    final json = await _apiClient.post(
      '/api/employees/advances',
      data: {
        'employee_id': employeeId,
        'advance_date': advanceDate,
        'amount': amount,
        if (reason.isNotEmpty) 'reason': reason,
      },
    );
    final j = Map<String, dynamic>.from((json['advance'] as Map?) ?? json);
    return EmployeeAdvance(
      id: _asInt(j['id']),
      employeeId: _asInt(j['employee_id']),
      employeeName: (j['employee_name'] ?? '').toString(),
      advanceDate: (j['advance_date'] ?? '').toString(),
      amount: _asDouble(j['amount']),
      remainingAmount: _asDouble(j['remaining_amount'] ?? j['amount']),
      reason: (j['reason'] ?? '').toString(),
      advanceStatus: (j['advance_status'] ?? 'pending').toString(),
    );
  }

  @override
  Future<void> deleteAdvance(int id) async {
    await _apiClient.delete('/api/employees/advances/$id');
  }

  @override
  Future<UnsettledSummary> getUnsettledSummary({
    required int employeeId,
    required String upToDate,
  }) async {
    final json = await _apiClient.get(
      '/api/employees/unsettled-summary/$employeeId',
      queryParameters: {'up_to_date': upToDate},
    );
    final m = (json['summary'] as Map?) ?? json;
    return UnsettledSummary(
      unsettledHours: _asDouble(m['unsettled_hours']),
      unsettledEarnings: _asDouble(m['unsettled_earnings']),
      carriedForwardBalance: _asDouble(m['carried_forward_balance']),
      totalUpad: _asDouble(m['unsettled_upad'] ?? m['total_upad']),
      netPayable: _asDouble(m['net_payable'] ?? m['net_unsettled_due']),
    );
  }

  @override
  Future<List<SalarySettlement>> getSettlements({int? employeeId}) async {
    final json = await _apiClient.get(
      '/api/employees/settlements',
      queryParameters: employeeId != null ? {'employee_id': employeeId} : null,
    );
    final raw = (json['settlements'] as List?) ?? const [];
    return raw.whereType<Map>().map((row) {
      final j = Map<String, dynamic>.from(row);
      return SalarySettlement(
        id: _asInt(j['id']),
        employeeId: _asInt(j['employee_id']),
        employeeName: (j['employee_name'] ?? '').toString(),
        settlementDate: (j['settlement_date'] ?? '').toString(),
        endDate: (j['end_date'] ?? '').toString(),
        advanceDeducted: _asDouble(j['advance_deducted']),
        netPaid: _asDouble(j['net_paid']),
        remarks: (j['remarks'] ?? '').toString(),
      );
    }).toList();
  }

  @override
  Future<SalarySettlement> createSettlement({
    required int employeeId,
    required String settlementDate,
    required String endDate,
    required double advanceDeducted,
    required double netPaid,
    String remarks = '',
  }) async {
    final json = await _apiClient.post(
      '/api/employees/settlements',
      data: {
        'employee_id': employeeId,
        'settlement_date': settlementDate,
        'end_date': endDate,
        'advance_deducted': advanceDeducted,
        'net_paid': netPaid,
        if (remarks.isNotEmpty) 'remarks': remarks,
      },
    );
    final j = Map<String, dynamic>.from((json['settlement'] as Map?) ?? json);
    return SalarySettlement(
      id: _asInt(j['id']),
      employeeId: _asInt(j['employee_id']),
      employeeName: (j['employee_name'] ?? '').toString(),
      settlementDate: (j['settlement_date'] ?? '').toString(),
      endDate: (j['end_date'] ?? '').toString(),
      advanceDeducted: _asDouble(j['advance_deducted']),
      netPaid: _asDouble(j['net_paid']),
      remarks: (j['remarks'] ?? '').toString(),
    );
  }

  @override
  Future<void> deleteSettlement(int id) async {
    await _apiClient.delete('/api/employees/settlements/$id');
  }
}
