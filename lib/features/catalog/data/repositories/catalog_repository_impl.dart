import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._localDataSource);

  final CatalogLocalDataSource _localDataSource;

  @override
  Future<Result<List<CatalogItem>>> getItems() async {
    try {
      final models = await _localDataSource.getItems();
      return Success(models.map((m) => m.toEntity()).toList());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<CatalogItem>> restockItem({
    required String sku,
    required int addedUnits,
  }) async {
    try {
      final model = await _localDataSource.restockItem(
        sku: sku,
        addedUnits: addedUnits,
      );
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<CatalogItem>> addItem({
    required String sku,
    required String name,
    required ItemCategory category,
    required int quantity,
    required int reorderAt,
    required String binLocation,
  }) async {
    try {
      final model = await _localDataSource.addItem(
        sku: sku,
        name: name,
        category: category.name,
        quantity: quantity,
        reorderAt: reorderAt,
        binLocation: binLocation,
      );
      return Success(model.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }
}
