import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/data/datasources/inventory_remote_data_source.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';
import 'package:flutter_application_1/features/inventory/domain/repositories/inventory_repository.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  const InventoryRepositoryImpl(this._remoteDataSource);

  final InventoryRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<InventoryStockItem>>> getStock({
    ItemType type = ItemType.supplier,
    String? search,
  }) async {
    try {
      final models =
          await _remoteDataSource.getStock(type: type, search: search);
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<InventoryStockItem>> adjustStock({
    required int itemId,
    required String direction,
    required double qty,
    String note = '',
  }) async {
    try {
      final model = await _remoteDataSource.adjustStock(
        itemId: itemId,
        direction: direction,
        qty: qty,
        note: note,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<InventoryHistoryEntry>>> getHistory(int itemId) async {
    try {
      final models = await _remoteDataSource.getHistory(itemId);
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<InventoryStockHistoryDetail>> getHistoryDetail(
    int itemId,
  ) async {
    try {
      final detail = await _remoteDataSource.getHistoryDetail(itemId);
      return Success(detail.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
