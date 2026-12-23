import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';

abstract interface class CatalogRemoteDataSource {
  Future<List<CatalogItemModel>> getItems({String? search});

  Future<CatalogItemModel> createItem({
    required String name,
    required double weight,
    required String description,
  });

  Future<CatalogItemModel> updateItem({
    required int id,
    required String name,
    required double weight,
    required String description,
  });

  Future<void> deleteItem(int id);
}

class CatalogRemoteDataSourceImpl implements CatalogRemoteDataSource {
  const CatalogRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<CatalogItemModel>> getItems({String? search}) async {
    final trimmed = search?.trim() ?? '';
    final json = await _apiClient.get(
      '/api/items',
      queryParameters: trimmed.isEmpty ? null : {'search': trimmed},
    );
    final raw = (json['items'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => CatalogItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CatalogItemModel> createItem({
    required String name,
    required double weight,
    required String description,
  }) async {
    final json = await _apiClient.post(
      '/api/items',
      data: {
        'name': name,
        'weight': weight,
        if (description.isNotEmpty) 'description': description,
      },
    );
    final itemJson = Map<String, dynamic>.from((json['item'] as Map?) ?? const {});
    return CatalogItemModel.fromJson(itemJson);
  }

  @override
  Future<CatalogItemModel> updateItem({
    required int id,
    required String name,
    required double weight,
    required String description,
  }) async {
    final json = await _apiClient.put(
      '/api/items/$id',
      data: {
        'name': name,
        'weight': weight,
        'description': description,
      },
    );
    final itemJson = Map<String, dynamic>.from((json['item'] as Map?) ?? const {});
    return CatalogItemModel.fromJson(itemJson);
  }

  @override
  Future<void> deleteItem(int id) async {
    await _apiClient.delete('/api/items/$id');
  }
}
