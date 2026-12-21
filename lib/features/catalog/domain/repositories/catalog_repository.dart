import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

abstract interface class CatalogRepository {
  Future<Result<List<CatalogItem>>> getItems();

  Future<Result<CatalogItem>> restockItem({
    required String sku,
    required int addedUnits,
  });

  Future<Result<CatalogItem>> addItem({
    required String sku,
    required String name,
    required ItemCategory category,
    required int quantity,
    required int reorderAt,
    required String binLocation,
  });
}
