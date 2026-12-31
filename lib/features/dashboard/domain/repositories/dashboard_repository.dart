import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';

abstract interface class DashboardRepository {
  Future<Result<DashboardSummary>> getDashboard();

  Future<Result<DashboardItemDrilldown>> getItemDrilldown(int itemId);

  Future<Result<CustomerOpenDetails>> getCustomerOpenDetails(int customerId);
}
