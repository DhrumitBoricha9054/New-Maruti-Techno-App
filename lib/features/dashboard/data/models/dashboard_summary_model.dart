import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.kpis,
    required this.stockBalance,
    required this.recentInwards,
    required this.recentInwards24h,
    required this.openInwardCustomers,
    required this.todayPlatingUsed,
    required this.dailyActivity,
    required this.piMonthly,
    required this.inventoryAlerts,
    required this.allItems,
    required this.employeesToday,
  });

  final DashboardKpis kpis;
  final List<StockBalanceItem> stockBalance;
  final List<RecentInwardItem> recentInwards;
  final List<RecentInwardItem> recentInwards24h;
  final List<OpenInwardCustomerItem> openInwardCustomers;
  final List<TodayPlatingUsedItem> todayPlatingUsed;
  final List<DailyActivityPoint> dailyActivity;
  final List<PiMonthlyPoint> piMonthly;
  final List<InventoryAlertItem> inventoryAlerts;
  final List<DashboardItemSummary> allItems;
  final EmployeesTodaySummary employeesToday;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final kpisMap = (json['kpis'] as Map?) ?? const {};
    final rawBalance = (json['stockBalance'] as List?) ?? const [];
    final rawRecent =
        ((json['recentInwards'] ?? json['openInwards']) as List?) ?? const [];
    final raw24h =
        ((json['recentInwards24h'] ?? json['last24hInwards']) as List?) ??
            const [];
    final rawOpenCust = (json['openInwardCustomers'] as List?) ?? const [];
    final rawPlatingToday = (json['todayPlatingUsed'] as List?) ?? const [];
    final rawDaily = (json['dailyActivity'] as List?) ?? const [];
    final rawPiMonthly =
        ((json['piMonthly'] ?? json['monthlyPurchase']) as List?) ?? const [];
    final rawAlerts = (json['inventoryAlerts'] as List?) ?? const [];
    final rawAllItems = (json['allItems'] as List?) ?? const [];
    final empMap =
        ((json['employeesToday'] ?? json['employeeSummary']) as Map?) ??
            const {};

    List<RecentInwardItem> parseInwards(List<dynamic> list) {
      return list
          .whereType<Map>()
          .map(
            (row) => RecentInwardItem(
              id: _asInt(row['id']),
              inwardNo: (row['inwardNo'] ?? '').toString(),
              entryDate: (row['entryDate'] ?? '').toString(),
              customerName: (row['customerName'] ?? '').toString(),
              status: (row['status'] ?? 'pending').toString(),
            ),
          )
          .toList();
    }

    return DashboardSummaryModel(
      kpis: DashboardKpis(
        totalItems: _asInt(kpisMap['totalItems']),
        totalCustomers: _asInt(kpisMap['totalCustomers']),
        totalSuppliers: _asInt(kpisMap['totalSuppliers']),
        totalInwards: _asInt(kpisMap['totalInwards']),
        pendingInwards: _asInt(kpisMap['pendingInwards']),
        partialInwards: _asInt(kpisMap['partialInwards']),
        completedInwards: _asInt(kpisMap['completedInwards']),
        totalOutwards: _asInt(kpisMap['totalOutwards']),
      ),
      stockBalance: rawBalance
          .whereType<Map>()
          .map(
            (row) => StockBalanceItem(
              itemId: _asInt(row['itemId']),
              itemName: (row['itemName'] ?? '').toString(),
              remainingPcs: _asInt(row['remainingPcs']),
              remainingKg: _asDouble(row['remainingKg']),
            ),
          )
          .toList(),
      recentInwards: parseInwards(rawRecent),
      recentInwards24h: parseInwards(raw24h),
      openInwardCustomers: rawOpenCust
          .whereType<Map>()
          .map(
            (row) => OpenInwardCustomerItem(
              customerId: _asInt(row['customerId'] ?? row['id']),
              customerName: (row['customerName'] ?? '').toString(),
              voucherCount: _asInt(row['voucherCount']),
              pendingCount: _asInt(row['pendingCount']),
              partialCount: _asInt(row['partialCount']),
              totalPcs: _asInt(row['totalPcs']),
              totalNetKg: _asDouble(row['totalNetKg']),
              remainingPcs: _asInt(row['remainingPcs']),
              remainingNetKg: _asDouble(row['remainingNetKg']),
              inwardNos: ((row['inwardNos'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList(),
              referenceNos: ((row['referenceNos'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList(),
              status: (row['status'] ?? 'pending').toString(),
            ),
          )
          .toList(),
      todayPlatingUsed: rawPlatingToday
          .whereType<Map>()
          .map(
            (row) {
              final kg = _asDouble(row['totalKg']);
              final gm = row['totalGm'] != null
                  ? _asDouble(row['totalGm'])
                  : kg * 1000.0;
              return TodayPlatingUsedItem(
                metalItemId: _asInt(row['metalItemId'] ?? row['itemId']),
                metalItemName:
                    (row['metalItemName'] ?? row['itemName'] ?? '').toString(),
                process: (row['process'] ?? '').toString(),
                totalKg: kg,
                totalGm: gm,
                outwardCount: _asInt(row['outwardCount']),
              );
            },
          )
          .toList(),
      dailyActivity: rawDaily
          .whereType<Map>()
          .map(
            (row) => DailyActivityPoint(
              date: (row['date'] ?? '').toString(),
              label: (row['label'] ?? row['date'] ?? '').toString(),
              inwardCount: _asInt(row['inwardCount'] ?? row['inwards']),
              outwardCount: _asInt(row['outwardCount'] ?? row['outwards']),
            ),
          )
          .toList(),
      piMonthly: rawPiMonthly
          .whereType<Map>()
          .map(
            (row) {
              final subtotal = _asDouble(
                row['subtotal'] ?? row['nonGstTotal'] ?? row['withoutGst'],
              );
              final gst = _asDouble(
                row['gstAmount'] ?? row['gstTotal'] ?? row['gst'],
              );
              final total = _asDouble(row['grandTotal'] ?? row['total']);
              final month = (row['month'] ?? '').toString();
              return PiMonthlyPoint(
                month: month,
                label: (row['label'] ?? month).toString(),
                subtotal: subtotal,
                gstAmount: gst,
                grandTotal: total > 0 ? total : subtotal + gst,
                count: _asInt(row['count'] ?? row['piCount']),
              );
            },
          )
          .toList(),
      inventoryAlerts: rawAlerts
          .whereType<Map>()
          .map(
            (row) => InventoryAlertItem(
              id: _asInt(row['id'] ?? row['itemId']),
              name: (row['name'] ?? row['itemName'] ?? '').toString(),
              unitFormat: (row['unitFormat'] ?? 'PCS').toString(),
              stockQty: _asDouble(row['stockQty']),
            ),
          )
          .toList(),
      allItems: rawAllItems
          .whereType<Map>()
          .map(
            (row) => DashboardItemSummary(
              id: _asInt(row['id'] ?? row['itemId']),
              name: (row['name'] ?? row['itemName'] ?? '').toString(),
              itemType: (row['itemType'] ?? 'customer').toString(),
              inwardCount: _asInt(row['inwardCount']),
              outwardCount: _asInt(row['outwardCount']),
              piCount: _asInt(row['piCount']),
            ),
          )
          .toList(),
      employeesToday: EmployeesTodaySummary(
        date: (empMap['date'] ?? '').toString(),
        presentCount: _asInt(empMap['presentCount'] ?? empMap['present']),
        absentCount: _asInt(empMap['absentCount'] ?? empMap['absent']),
        totalHours: _asDouble(empMap['totalHours'] ?? empMap['hours']),
      ),
    );
  }

  DashboardSummary toEntity() {
    return DashboardSummary(
      kpis: kpis,
      stockBalance: stockBalance,
      recentInwards: recentInwards,
      recentInwards24h: recentInwards24h,
      openInwardCustomers: openInwardCustomers,
      todayPlatingUsed: todayPlatingUsed,
      dailyActivity: dailyActivity,
      piMonthly: piMonthly,
      inventoryAlerts: inventoryAlerts,
      allItems: allItems,
      employeesToday: employeesToday,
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
