import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/data/datasources/inward_remote_data_source.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class InwardRepositoryImpl implements InwardRepository {
  const InwardRepositoryImpl(this._remoteDataSource);

  final InwardRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<InwardReceipt>>> getReceipts({
    String? search,
    InwardStatus? status,
    String? from,
    String? to,
    int? customerId,
  }) async {
    try {
      final models = await _remoteDataSource.getReceipts(
        search: search,
        status: status,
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
      return Success(await _remoteDataSource.getNextNumber());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<InwardReceipt>> createReceipt({
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.createReceipt(
        inwardNo: inwardNo,
        referenceNo: referenceNo,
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
  Future<Result<InwardReceipt>> updateReceipt({
    required int id,
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.updateReceipt(
        id: id,
        inwardNo: inwardNo,
        referenceNo: referenceNo,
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
  Future<Result<void>> deleteReceipt(int id) async {
    try {
      await _remoteDataSource.deleteReceipt(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
