import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';
import 'package:flutter_application_1/features/inventory/domain/repositories/inventory_repository.dart';

class GetInventoryStockParams extends Equatable {
  const GetInventoryStockParams({
    this.type = ItemType.supplier,
    this.search,
  });

  final ItemType type;
  final String? search;

  @override
  List<Object?> get props => [type, search];
}

class GetInventoryStock
    implements UseCase<List<InventoryStockItem>, GetInventoryStockParams> {
  const GetInventoryStock(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Result<List<InventoryStockItem>>> call([
    GetInventoryStockParams params = const GetInventoryStockParams(),
  ]) {
    return _repository.getStock(type: params.type, search: params.search);
  }
}

class AdjustInventoryParams extends Equatable {
  const AdjustInventoryParams({
    required this.itemId,
    required this.direction,
    required this.qty,
    this.note = '',
  });

  final int itemId;
  final String direction;
  final double qty;
  final String note;

  @override
  List<Object?> get props => [itemId, direction, qty, note];
}

class AdjustInventoryStock
    implements UseCase<InventoryStockItem, AdjustInventoryParams> {
  const AdjustInventoryStock(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Result<InventoryStockItem>> call(AdjustInventoryParams params) {
    if (params.qty <= 0) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Adjustment quantity must be greater than zero.'),
        ),
      );
    }
    return _repository.adjustStock(
      itemId: params.itemId,
      direction: params.direction,
      qty: double.parse(params.qty.toStringAsFixed(3)),
      note: params.note.trim(),
    );
  }
}

class GetInventoryHistory
    implements UseCase<List<InventoryHistoryEntry>, int> {
  const GetInventoryHistory(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Result<List<InventoryHistoryEntry>>> call(int itemId) {
    return _repository.getHistory(itemId);
  }
}

class GetInventoryHistoryDetail
    implements UseCase<InventoryStockHistoryDetail, int> {
  const GetInventoryHistoryDetail(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Result<InventoryStockHistoryDetail>> call(int itemId) {
    return _repository.getHistoryDetail(itemId);
  }
}
