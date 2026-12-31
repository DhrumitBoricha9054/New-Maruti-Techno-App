import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/repositories/dashboard_repository.dart';

class GetDashboardSummary implements UseCase<DashboardSummary, NoParams> {
  const GetDashboardSummary(this._repository);

  final DashboardRepository _repository;

  @override
  Future<Result<DashboardSummary>> call([NoParams params = const NoParams()]) {
    return _repository.getDashboard();
  }
}

class GetDashboardItemDrilldown
    implements UseCase<DashboardItemDrilldown, int> {
  const GetDashboardItemDrilldown(this._repository);

  final DashboardRepository _repository;

  @override
  Future<Result<DashboardItemDrilldown>> call(int itemId) {
    return _repository.getItemDrilldown(itemId);
  }
}

class GetDashboardCustomerOpenDetails
    implements UseCase<CustomerOpenDetails, int> {
  const GetDashboardCustomerOpenDetails(this._repository);

  final DashboardRepository _repository;

  @override
  Future<Result<CustomerOpenDetails>> call(int customerId) {
    return _repository.getCustomerOpenDetails(customerId);
  }
}
