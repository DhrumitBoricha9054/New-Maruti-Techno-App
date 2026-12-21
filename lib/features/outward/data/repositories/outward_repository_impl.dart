import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_local_data_source.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';

class OutwardRepositoryImpl implements OutwardRepository {
  const OutwardRepositoryImpl(this._localDataSource);

  final OutwardLocalDataSource _localDataSource;

  @override
  Future<Result<List<OutwardOrder>>> getOrders() async {
    try {
      final models = await _localDataSource.getOrders();
      return Success(models.map((m) => m.toEntity()).toList());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<OutwardOrder>> updateOrderStatus({
    required String orderId,
    required OutwardStatus status,
  }) async {
    try {
      final model = await _localDataSource.updateOrderStatus(
        orderId: orderId,
        status: status.name,
      );
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<OutwardOrder>> createOrder({
    required String clientName,
    required String carrier,
    required String destination,
    required int units,
  }) async {
    try {
      final model = await _localDataSource.createOrder(
        clientName: clientName,
        carrier: carrier,
        destination: destination,
        units: units,
      );
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }
}
