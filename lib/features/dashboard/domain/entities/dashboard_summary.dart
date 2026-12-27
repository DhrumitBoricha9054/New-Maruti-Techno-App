import 'package:equatable/equatable.dart';

class DashboardKpis extends Equatable {
  const DashboardKpis({
    required this.totalItems,
    required this.totalCustomers,
    this.totalSuppliers = 0,
    required this.totalInwards,
    required this.pendingInwards,
    required this.partialInwards,
    required this.completedInwards,
    required this.totalOutwards,
  });

  final int totalItems;
  final int totalCustomers;
  final int totalSuppliers;
  final int totalInwards;
  final int pendingInwards;
  final int partialInwards;
  final int completedInwards;
  final int totalOutwards;

  @override
  List<Object?> get props => [
        totalItems,
        totalCustomers,
        totalSuppliers,
        totalInwards,
        pendingInwards,
        partialInwards,
        completedInwards,
        totalOutwards,
      ];
}

class StockBalanceItem extends Equatable {
  const StockBalanceItem({
    required this.itemId,
    required this.itemName,
    required this.remainingPcs,
    required this.remainingKg,
  });

  final int itemId;
  final String itemName;
  final int remainingPcs;
  final double remainingKg;

  @override
  List<Object?> get props => [itemId, itemName, remainingPcs, remainingKg];
}

class RecentInwardItem extends Equatable {
  const RecentInwardItem({
    required this.id,
    required this.inwardNo,
    required this.entryDate,
    required this.customerName,
    required this.status,
  });

  final int id;
  final String inwardNo;
  final String entryDate;
  final String customerName;
  final String status;

  @override
  List<Object?> get props => [id, inwardNo, entryDate, customerName, status];
}

class DailyActivityPoint extends Equatable {
  const DailyActivityPoint({
    required this.date,
    required this.label,
    required this.inwardCount,
    required this.outwardCount,
  });

  final String date;
  final String label;
  final int inwardCount;
  final int outwardCount;

  @override
  List<Object?> get props => [date, label, inwardCount, outwardCount];
}

class InventoryAlertItem extends Equatable {
  const InventoryAlertItem({
    required this.id,
    required this.name,
    required this.unitFormat,
    required this.stockQty,
  });

  final int id;
  final String name;
  final String unitFormat;
  final double stockQty;

  @override
  List<Object?> get props => [id, name, unitFormat, stockQty];
}

class DashboardItemSummary extends Equatable {
  const DashboardItemSummary({
    required this.id,
    required this.name,
    required this.itemType,
    required this.inwardCount,
    required this.outwardCount,
    required this.piCount,
  });

  final int id;
  final String name;
  final String itemType;
  final int inwardCount;
  final int outwardCount;
  final int piCount;

  @override
  List<Object?> get props =>
      [id, name, itemType, inwardCount, outwardCount, piCount];
}

class EmployeesTodaySummary extends Equatable {
  const EmployeesTodaySummary({
    this.date = '',
    this.presentCount = 0,
    this.absentCount = 0,
    this.totalHours = 0.0,
  });

  final String date;
  final int presentCount;
  final int absentCount;
  final double totalHours;

  @override
  List<Object?> get props => [date, presentCount, absentCount, totalHours];
}

class DashboardItemDrilldown extends Equatable {
  const DashboardItemDrilldown({
    this.inwards = const [],
    this.outwards = const [],
    this.purchases = const [],
  });

  final List<Map<String, dynamic>> inwards;
  final List<Map<String, dynamic>> outwards;
  final List<Map<String, dynamic>> purchases;

  @override
  List<Object?> get props => [inwards, outwards, purchases];
}

class PiMonthlyPoint extends Equatable {
  const PiMonthlyPoint({
    required this.month,
    this.label = '',
    this.subtotal = 0.0,
    this.gstAmount = 0.0,
    this.grandTotal = 0.0,
    this.count = 0,
  });

  final String month;
  final String label;
  final double subtotal;
  final double gstAmount;
  final double grandTotal;
  final int count;

  @override
  List<Object?> get props => [
        month,
        label,
        subtotal,
        gstAmount,
        grandTotal,
        count,
      ];
}

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.kpis,
    required this.stockBalance,
    required this.recentInwards,
    this.recentInwards24h = const [],
    this.dailyActivity = const [],
    this.piMonthly = const [],
    this.inventoryAlerts = const [],
    this.allItems = const [],
    this.employeesToday = const EmployeesTodaySummary(),
  });

  final DashboardKpis kpis;
  final List<StockBalanceItem> stockBalance;
  final List<RecentInwardItem> recentInwards;
  final List<RecentInwardItem> recentInwards24h;
  final List<DailyActivityPoint> dailyActivity;
  final List<PiMonthlyPoint> piMonthly;
  final List<InventoryAlertItem> inventoryAlerts;
  final List<DashboardItemSummary> allItems;
  final EmployeesTodaySummary employeesToday;

  int get totalRemainingPcs =>
      stockBalance.fold<int>(0, (sum, item) => sum + item.remainingPcs);

  double get totalRemainingKg =>
      stockBalance.fold<double>(0, (sum, item) => sum + item.remainingKg);

  @override
  List<Object?> get props => [
        kpis,
        stockBalance,
        recentInwards,
        recentInwards24h,
        dailyActivity,
        piMonthly,
        inventoryAlerts,
        allItems,
        employeesToday,
      ];
}
