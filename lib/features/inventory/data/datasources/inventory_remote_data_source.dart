import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/data/models/inventory_models.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';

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

  Future<InventoryStockHistoryDetailModel> getHistoryDetail(
    int itemId, {
    String? from,
    String? to,
  });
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
  Future<InventoryStockHistoryDetailModel> getHistoryDetail(
    int itemId, {
    String? from,
    String? to,
  }) async {
    final query = <String, dynamic>{};
    if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
    if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();
    final json = await _apiClient.get(
      '/api/inventory/$itemId/history',
      queryParameters: query.isEmpty ? null : query,
    );
    final rawHistory =
        (json['transactions'] as List?) ??
        (json['history'] as List?) ??
        const [];
    final rawBatches = (json['batches'] as List?) ?? const [];
    final rawDateWise = (json['dateWiseUsage'] as List?) ?? const [];
    final rawTotal = (json['dateWiseTotal'] as Map?) ?? const {};

    double toDouble(dynamic v) => v is double
        ? v
        : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);

    final dateWiseUsage = rawDateWise.whereType<Map>().map((e) {
      final kg = toDouble(e['totalUsedKg']);
      final gm = e['totalUsedGm'] != null ? toDouble(e['totalUsedGm']) : kg * 1000.0;
      return DateWiseUsageItem(
        date: (e['date'] ?? '').toString(),
        totalUsedKg: kg,
        totalUsedGm: gm,
      );
    }).toList();

    final totKg = toDouble(rawTotal['totalUsedKg']);
    final totGm = rawTotal['totalUsedGm'] != null
        ? toDouble(rawTotal['totalUsedGm'])
        : totKg * 1000.0;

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
      dateWiseUsage: dateWiseUsage,
      dateWiseTotal: DateWiseUsageTotal(
        from: (rawTotal['from'] ?? '').toString(),
        to: (rawTotal['to'] ?? '').toString(),
        totalUsedKg: totKg,
        totalUsedGm: totGm,
      ),
    );
  }
}
