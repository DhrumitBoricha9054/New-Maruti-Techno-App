import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.kpis,
    required this.stockBalance,
    required this.recentInwards,
  });

  final DashboardKpis kpis;
  final List<StockBalanceItem> stockBalance;
  final List<RecentInwardItem> recentInwards;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final kpisMap = (json['kpis'] as Map?) ?? const {};
    final rawBalance = (json['stockBalance'] as List?) ?? const [];
    final rawRecent = (json['recentInwards'] as List?) ?? const [];

    return DashboardSummaryModel(
      kpis: DashboardKpis(
        totalItems: _asInt(kpisMap['totalItems']),
        totalCustomers: _asInt(kpisMap['totalCustomers']),
        totalInwards: _asInt(kpisMap['totalInwards']),
        pendingInwards: _asInt(kpisMap['pendingInwards']),
        partialInwards: _asInt(kpisMap['partialInwards']),
        completedInwards: _asInt(kpisMap['completedInwards']),
        totalOutwards: _asInt(kpisMap['totalOutwards']),
      ),
      stockBalance: rawBalance
          .whereType<Map>()
          .map((row) => StockBalanceItem(
                itemId: _asInt(row['itemId']),
                itemName: (row['itemName'] ?? '').toString(),
                remainingPcs: _asInt(row['remainingPcs']),
                remainingKg: _asDouble(row['remainingKg']),
              ))
          .toList(),
      recentInwards: rawRecent
          .whereType<Map>()
          .map((row) => RecentInwardItem(
                id: _asInt(row['id']),
                inwardNo: (row['inwardNo'] ?? '').toString(),
                entryDate: (row['entryDate'] ?? '').toString(),
                customerName: (row['customerName'] ?? '').toString(),
                status: (row['status'] ?? 'pending').toString(),
              ))
          .toList(),
    );
  }

  DashboardSummary toEntity() {
    return DashboardSummary(
      kpis: kpis,
      stockBalance: stockBalance,
      recentInwards: recentInwards,
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}
