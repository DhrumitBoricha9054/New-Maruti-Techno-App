import 'package:equatable/equatable.dart';

class DashboardKpis extends Equatable {
  const DashboardKpis({
    required this.totalItems,
    required this.totalCustomers,
    required this.totalInwards,
    required this.pendingInwards,
    required this.partialInwards,
    required this.completedInwards,
    required this.totalOutwards,
  });

  final int totalItems;
  final int totalCustomers;
  final int totalInwards;
  final int pendingInwards;
  final int partialInwards;
  final int completedInwards;
  final int totalOutwards;

  @override
  List<Object?> get props => [
        totalItems,
        totalCustomers,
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

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.kpis,
    required this.stockBalance,
    required this.recentInwards,
  });

  final DashboardKpis kpis;
  final List<StockBalanceItem> stockBalance;
  final List<RecentInwardItem> recentInwards;

  int get totalRemainingPcs =>
      stockBalance.fold<int>(0, (sum, item) => sum + item.remainingPcs);

  double get totalRemainingKg =>
      stockBalance.fold<double>(0, (sum, item) => sum + item.remainingKg);

  @override
  List<Object?> get props => [kpis, stockBalance, recentInwards];
}
