import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/dashboard/data/models/dashboard_summary_model.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';

abstract interface class DashboardRemoteDataSource {
  Future<DashboardSummaryModel> getDashboard();

  Future<DashboardItemDrilldown> getItemDrilldown(int itemId);

  Future<CustomerOpenDetails> getCustomerOpenDetails(int customerId);
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  const DashboardRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<DashboardSummaryModel> getDashboard() async {
    final json = await _apiClient.get('/api/dashboard');
    return DashboardSummaryModel.fromJson(json);
  }

  @override
  Future<DashboardItemDrilldown> getItemDrilldown(int itemId) async {
    final json = await _apiClient.get('/api/dashboard/item/$itemId/entries');
    List<Map<String, dynamic>> mapList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return DashboardItemDrilldown(
      inwards: mapList(json['inwards']),
      outwards: mapList(json['outwards']),
      purchases: mapList(json['purchases']),
    );
  }

  @override
  Future<CustomerOpenDetails> getCustomerOpenDetails(int customerId) async {
    final json = await _apiClient.get(
      '/api/dashboard/customer/$customerId/open-details',
    );
    final cust = (json['customer'] as Map?) ?? const {};
    List<Map<String, dynamic>> mapList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return CustomerOpenDetails(
      customerId: cust['id'] is int
          ? cust['id'] as int
          : int.tryParse((cust['id'] ?? customerId).toString()) ?? customerId,
      customerName: (cust['name'] ?? '').toString(),
      phone: (cust['phone'] ?? '').toString(),
      email: (cust['email'] ?? '').toString(),
      inwards: mapList(json['inwards']),
      outwards: mapList(json['outwards']),
    );
  }
}
