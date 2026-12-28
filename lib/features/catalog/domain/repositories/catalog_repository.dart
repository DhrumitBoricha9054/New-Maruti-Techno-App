import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

abstract interface class CatalogRepository {
  Future<Result<List<PlatingProcessOption>>> getPlatingProcesses();

  Future<Result<List<CatalogItem>>> getItems({String? search, ItemType? type});

  Future<Result<CatalogItem>> createItem({
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  });

  Future<Result<CatalogItem>> updateItem({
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

  Future<Result<void>> deleteItem(int id);
}
