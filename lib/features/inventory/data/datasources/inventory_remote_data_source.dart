import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/data/models/inventory_models.dart';

abstract interface class InventoryRemoteDataSource {
  Future<List<InventoryStockItemModel>> getStock({
    ItemType type = ItemType.supplier,
    String? search,
  });

  Future<InventoryStockItemModel> adjustStock({
    required int itemId,
    required String direction,
    required double qty,
    String note = '',
  });

  Future<List<InventoryHistoryEntryModel>> getHistory(int itemId);

  Future<InventoryStockHistoryDetailModel> getHistoryDetail(int itemId);
}

class InventoryRemoteDataSourceImpl implements InventoryRemoteDataSource {
  const InventoryRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<InventoryStockItemModel>> getStock({
    ItemType type = ItemType.supplier,
    String? search,
  }) async {
    final query = <String, dynamic>{
      'type': type.apiValue,
    };
    final trimmed = search?.trim() ?? '';
    if (trimmed.isNotEmpty) query['search'] = trimmed;

    final json = await _apiClient.get('/api/inventory', queryParameters: query);
    final raw = (json['items'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map(
          (e) => InventoryStockItemModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<InventoryStockItemModel> adjustStock({
    required int itemId,
    required String direction,
    required double qty,
    String note = '',
  }) async {
    final json = await _apiClient.post(
      '/api/inventory/$itemId/adjust',
      data: {
        'direction': direction,
        'qty': qty,
        if (note.isNotEmpty) 'note': note,
      },
    );
    return InventoryStockItemModel.fromJson(
      Map<String, dynamic>.from((json['item'] as Map?) ?? const {}),
    );
  }

  @override
  Future<List<InventoryHistoryEntryModel>> getHistory(int itemId) async {
    final detail = await getHistoryDetail(itemId);
    return detail.history;
  }

  @override
  Future<InventoryStockHistoryDetailModel> getHistoryDetail(int itemId) async {
    final json = await _apiClient.get('/api/inventory/$itemId/history');
    final rawHistory = (json['history'] as List?) ?? const [];
    final rawBatches = (json['batches'] as List?) ?? const [];
    return InventoryStockHistoryDetailModel(
      history: rawHistory
          .whereType<Map>()
          .map(
            (e) => InventoryHistoryEntryModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      batches: rawBatches
          .whereType<Map>()
          .map(
            (e) => InventoryStockBatchModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}
