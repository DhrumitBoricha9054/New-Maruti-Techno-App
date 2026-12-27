import 'package:equatable/equatable.dart';

class Employee extends Equatable {
  const Employee({
    required this.id,
    required this.name,
    this.phone = '',
    this.hourlyRate = 0.0,
    this.designation = '',
    this.notes = '',
    this.isActive = true,
    this.unsettledHours = 0.0,
    this.unsettledEarnings = 0.0,
    this.carriedForwardBalance = 0.0,
    this.unsettledUpad = 0.0,
    this.netUnsettledDue = 0.0,
  });

  final int id;
  final String name;
  final String phone;
  final double hourlyRate;
  final String designation;
  final String notes;
  final bool isActive;
  final double unsettledHours;
  final double unsettledEarnings;
  final double carriedForwardBalance;
  final double unsettledUpad;
  final double netUnsettledDue;

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        hourlyRate,
        designation,
        notes,
        isActive,
        unsettledHours,
        unsettledEarnings,
        carriedForwardBalance,
        unsettledUpad,
        netUnsettledDue,
      ];
}

class DailyAttendanceRecord extends Equatable {
  const DailyAttendanceRecord({
    required this.employeeId,
    required this.employeeName,
    this.hoursWorked = 0.0,
    this.notes = '',
    this.isSettled = false,
  });

  final int employeeId;
  final String employeeName;
  final double hoursWorked;
  final String notes;
  final bool isSettled;

  @override
  List<Object?> get props =>
      [employeeId, employeeName, hoursWorked, notes, isSettled];
}

class EmployeeAdvance extends Equatable {
  const EmployeeAdvance({
    required this.id,
    required this.employeeId,
    this.employeeName = '',
    required this.advanceDate,
    required this.amount,
    this.remainingAmount = 0.0,
    this.reason = '',
    this.advanceStatus = 'pending',
  });

  final int id;
  final int employeeId;
  final String employeeName;
  final String advanceDate;
  final double amount;
  final double remainingAmount;
  final String reason;
  final String advanceStatus;

  @override
  List<Object?> get props => [
        id,
        employeeId,
        employeeName,
        advanceDate,
        amount,
        remainingAmount,
        reason,
        advanceStatus,
      ];
}

class UnsettledSummary extends Equatable {
  const UnsettledSummary({
    this.unsettledHours = 0.0,
    this.unsettledEarnings = 0.0,
    this.carriedForwardBalance = 0.0,
    this.totalUpad = 0.0,
    this.netPayable = 0.0,
  });

  final double unsettledHours;
  final double unsettledEarnings;
  final double carriedForwardBalance;
  final double totalUpad;
  final double netPayable;

  @override
  List<Object?> get props => [
        unsettledHours,
        unsettledEarnings,
        carriedForwardBalance,
        totalUpad,
        netPayable,
      ];
}

class SalarySettlement extends Equatable {
  const SalarySettlement({
    required this.id,
    required this.employeeId,
    this.employeeName = '',
    required this.settlementDate,
    required this.endDate,
    this.advanceDeducted = 0.0,
    this.netPaid = 0.0,
    this.remarks = '',
  });

  final int id;
  final int employeeId;
  final String employeeName;
  final String settlementDate;
  final String endDate;
  final double advanceDeducted;
  final double netPaid;
  final String remarks;

  @override
  List<Object?> get props => [
        id,
        employeeId,
        employeeName,
        settlementDate,
        endDate,
        advanceDeducted,
        netPaid,
        remarks,
      ];
}
