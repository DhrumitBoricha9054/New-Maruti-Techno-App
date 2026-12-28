import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._remoteDataSource);

  final CatalogRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<PlatingProcessOption>>> getPlatingProcesses() async {
    try {
      return Success(await _remoteDataSource.getPlatingProcesses());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<List<CatalogItem>>> getItems({
    String? search,
    ItemType? type,
  }) async {
    try {
      final models = await _remoteDataSource.getItems(search: search, type: type);
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<CatalogItem>> createItem({
    required String name,
    ItemType itemType = ItemType.customer,
    required double weight,
    required String description,
    String process = '',
    String surfaceArea = '',
    String micron = '',
    String unitFormat = 'PCS',
  }) async {
    try {
      final model = await _remoteDataSource.createItem(
        name: name,
        itemType: itemType,
        weight: weight,
        description: description,
        process: process,
        surfaceArea: surfaceArea,
        micron: micron,
        unitFormat: unitFormat,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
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
  }) async {
    try {
      final model = await _remoteDataSource.updateItem(
        id: id,
        name: name,
        itemType: itemType,
        weight: weight,
        description: description,
        process: process,
        surfaceArea: surfaceArea,
        micron: micron,
        unitFormat: unitFormat,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteItem(int id) async {
    try {
      await _remoteDataSource.deleteItem(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
