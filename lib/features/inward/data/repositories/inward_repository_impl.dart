import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/data/datasources/inward_local_data_source.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class InwardRepositoryImpl implements InwardRepository {
  const InwardRepositoryImpl(this._localDataSource);

  final InwardLocalDataSource _localDataSource;

  @override
  Future<Result<List<InwardReceipt>>> getReceipts() async {
    try {
      final models = await _localDataSource.getReceipts();
      return Success(models.map((m) => m.toEntity()).toList());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<InwardReceipt>> verifyQc(String receiptId) async {
    try {
      final model = await _localDataSource.verifyQc(receiptId);
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<InwardReceipt>> createReceipt({
    required String supplierName,
    required String itemName,
    required int quantity,
    required String dock,
  }) async {
    try {
      final model = await _localDataSource.createReceipt(
        supplierName: supplierName,
        itemName: itemName,
        quantity: quantity,
        dock: dock,
      );
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }
}
