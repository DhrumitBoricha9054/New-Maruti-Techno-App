import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

abstract interface class CatalogRemoteDataSource {
  Future<List<PlatingProcessOption>> getPlatingProcesses();

  Future<List<CatalogItemModel>> getItems({String? search, ItemType? type});

  Future<CatalogItemModel> createItem({
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  });

  Future<CatalogItemModel> updateItem({
    required int id,
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  });

  Future<void> deleteItem(int id);
}

class CatalogRemoteDataSourceImpl implements CatalogRemoteDataSource {
  const CatalogRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PlatingProcessOption>> getPlatingProcesses() async {
    final json = await _apiClient.get('/api/items/processes');
    final raw = (json['processes'] as List?) ?? const [];
    return raw.whereType<Map>().map((row) {
      final rawDensity = row['density'];
      return PlatingProcessOption(
        value: (row['value'] ?? row['label'] ?? '').toString(),
        label: (row['label'] ?? row['value'] ?? '').toString(),
        density: rawDensity == null
            ? null
            : (rawDensity is num
                ? rawDensity.toDouble()
                : double.tryParse(rawDensity.toString())),
      );
    }).toList();
  }

  @override
  Future<List<CatalogItemModel>> getItems({
    String? search,
    ItemType? type,
  }) async {
    final query = <String, dynamic>{};
    final trimmed = search?.trim() ?? '';
    if (trimmed.isNotEmpty) query['search'] = trimmed;
    if (type != null) query['type'] = type.apiValue;

    final json = await _apiClient.get(
      '/api/items',
      queryParameters: query.isEmpty ? null : query,
    );
    final raw = (json['items'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => CatalogItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Map<String, dynamic> _buildPayload({
    required String name,
    required ItemType itemType,
    required double weight,
    required String description,
    required String process,
    required String surfaceArea,
    required String micron,
    required String unitFormat,
  }) {
    final isCustomer = itemType == ItemType.customer;
    return {
      'name': name,
      'itemType': itemType.apiValue,
      'weight': isCustomer ? weight : 0,
      'description': description,
      if (isCustomer) ...{
        if (process.isNotEmpty) 'process': process,
        'surfaceArea': surfaceArea.isEmpty ? null : surfaceArea,
        'micron': micron.isEmpty ? null : micron,
      } else ...{
        'unitFormat': unitFormat,
      },
    };
  }

  @override
  Future<CatalogItemModel> createItem({
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  }) async {
    final json = await _apiClient.post(
      '/api/items',
      data: _buildPayload(
        name: name,
        itemType: itemType,
        weight: weight,
        description: description,
        process: process,
        surfaceArea: surfaceArea,
        micron: micron,
        unitFormat: unitFormat,
      ),
    );
    final itemJson =
        Map<String, dynamic>.from((json['item'] as Map?) ?? const {});
    return CatalogItemModel.fromJson(itemJson);
  }

  @override
  Future<CatalogItemModel> updateItem({
    required int id,
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  }) async {
    final json = await _apiClient.put(
      '/api/items/$id',
      data: _buildPayload(
        name: name,
        itemType: itemType,
        weight: weight,
        description: description,
        process: process,
        surfaceArea: surfaceArea,
        micron: micron,
        unitFormat: unitFormat,
      ),
    );
    final itemJson =
        Map<String, dynamic>.from((json['item'] as Map?) ?? const {});
    return CatalogItemModel.fromJson(itemJson);
  }

  @override
  Future<void> deleteItem(int id) async {
    await _apiClient.delete('/api/items/$id');
  }
}
