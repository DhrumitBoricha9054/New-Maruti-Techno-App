import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

abstract interface class CatalogRepository {
  Future<Result<List<CatalogItem>>> getItems({String? search});

  Future<Result<CatalogItem>> createItem({
    required String name,
    required double weight,
    required String description,
  });

  Future<Result<CatalogItem>> updateItem({
    required int id,
    required String name,
    required double weight,
    required String description,
  });

  Future<Result<void>> deleteItem(int id);
}
