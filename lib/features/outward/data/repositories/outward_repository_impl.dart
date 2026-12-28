import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_remote_data_source.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';

class OutwardRepositoryImpl implements OutwardRepository {
  const OutwardRepositoryImpl(this._remoteDataSource);

  final OutwardRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<OutwardOrder>>> getOrders({
    String? search,
    String? from,
    String? to,
    int? customerId,
  }) async {
    try {
      final models = await _remoteDataSource.getOrders(
        search: search,
        from: from,
        to: to,
        customerId: customerId,
      );
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String>> getNextNumber() async {
    try {
      final number = await _remoteDataSource.getNextNumber();
      return Success(number);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<int>>> getOpenCustomerIds() async {
    try {
      final ids = await _remoteDataSource.getOpenCustomerIds();
      return Success(ids);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<AvailableCustomerStock>>> getAvailableStock({
    required int customerId,
    int? excludeOutwardId,
  }) async {
    try {
      final stock = await _remoteDataSource.getAvailableStock(
        customerId: customerId,
        excludeOutwardId: excludeOutwardId,
      );
      return Success(stock);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<OutwardOrder>> createOrder({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.createOrder(
        outwardNo: outwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<OutwardOrder>> updateOrder({
    required int id,
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.updateOrder(
        id: id,
        outwardNo: outwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteOrder(int id) async {
    try {
      await _remoteDataSource.deleteOrder(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
