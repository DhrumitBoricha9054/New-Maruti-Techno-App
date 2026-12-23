import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/repositories/dashboard_repository.dart';

class GetDashboardSummary implements UseCase<DashboardSummary, NoParams> {
  const GetDashboardSummary(this._repository);

  final DashboardRepository _repository;

  @override
  Future<Result<DashboardSummary>> call(NoParams params) {
    return _repository.getDashboard();
  }
}
