import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/pi/data/datasources/pi_remote_data_source.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';
import 'package:flutter_application_1/features/pi/domain/repositories/pi_repository.dart';

class PiRepositoryImpl implements PiRepository {
  const PiRepositoryImpl(this._remoteDataSource);

  final PiRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<PurchaseOrder>>> getPurchases({
    String? search,
    String? from,
    String? to,
    int? supplierId,
  }) async {
    try {
      final models = await _remoteDataSource.getPurchases(
        search: search,
        from: from,
        to: to,
        supplierId: supplierId,
      );
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<PurchaseOrder>> getPurchaseDetail(int id) async {
    try {
      final model = await _remoteDataSource.getPurchaseDetail(id);
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<PurchaseOrder>> createPurchase({
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.createPurchase(
        challanNo: challanNo,
        entryDate: entryDate,
        supplierId: supplierId,
        note: note,
        gstEnabled: gstEnabled,
        gstPercent: gstPercent,
        items: items,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<PurchaseOrder>> updatePurchase({
    required int id,
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  }) async {
    try {
      final model = await _remoteDataSource.updatePurchase(
        id: id,
        challanNo: challanNo,
        entryDate: entryDate,
        supplierId: supplierId,
        note: note,
        gstEnabled: gstEnabled,
        gstPercent: gstPercent,
        items: items,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deletePurchase(int id) async {
    try {
      await _remoteDataSource.deletePurchase(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
