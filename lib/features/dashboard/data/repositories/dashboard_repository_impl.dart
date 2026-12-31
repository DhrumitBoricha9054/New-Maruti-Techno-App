import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._remoteDataSource);

  final DashboardRemoteDataSource _remoteDataSource;

  @override
  Future<Result<DashboardSummary>> getDashboard() async {
    try {
      final model = await _remoteDataSource.getDashboard();
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<DashboardItemDrilldown>> getItemDrilldown(int itemId) async {
    try {
      final drilldown = await _remoteDataSource.getItemDrilldown(itemId);
      return Success(drilldown);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<CustomerOpenDetails>> getCustomerOpenDetails(
    int customerId,
  ) async {
    try {
      final details = await _remoteDataSource.getCustomerOpenDetails(customerId);
      return Success(details);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
