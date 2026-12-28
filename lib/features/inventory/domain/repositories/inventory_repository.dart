import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';

abstract interface class InventoryRepository {
  Future<Result<List<InventoryStockItem>>> getStock({
    ItemType type = ItemType.supplier,
    String? search,
  });

  Future<Result<InventoryStockItem>> adjustStock({
    required int itemId,
    required String direction,
    required double qty,
    String note = '',
  });

  Future<Result<List<InventoryHistoryEntry>>> getHistory(int itemId);

  Future<Result<InventoryStockHistoryDetail>> getHistoryDetail(int itemId);
}
