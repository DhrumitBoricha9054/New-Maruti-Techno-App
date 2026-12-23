import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/dashboard/data/models/dashboard_summary_model.dart';

abstract interface class DashboardRemoteDataSource {
  Future<DashboardSummaryModel> getDashboard();
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  const DashboardRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<DashboardSummaryModel> getDashboard() async {
    final json = await _apiClient.get('/api/dashboard');
    return DashboardSummaryModel.fromJson(json);
  }
}
