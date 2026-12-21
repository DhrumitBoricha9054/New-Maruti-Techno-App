import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';

class GetCatalogItems implements UseCase<List<CatalogItem>, NoParams> {
  const GetCatalogItems(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<List<CatalogItem>>> call(NoParams params) {
    return _repository.getItems();
  }
}

class RestockItemParams extends Equatable {
  const RestockItemParams({
    required this.sku,
    required this.addedUnits,
  });

  final String sku;
  final int addedUnits;

  @override
  List<Object?> get props => [sku, addedUnits];
}

class RestockCatalogItem implements UseCase<CatalogItem, RestockItemParams> {
  const RestockCatalogItem(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<CatalogItem>> call(RestockItemParams params) {
    if (params.addedUnits <= 0) {
      return Future.value(
        const FailureResult(ValidationFailure('Restock quantity must be positive.')),
      );
    }
    return _repository.restockItem(
      sku: params.sku,
      addedUnits: params.addedUnits,
    );
  }
}

class AddCatalogItemParams extends Equatable {
  const AddCatalogItemParams({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.reorderAt,
    required this.binLocation,
  });

  final String sku;
  final String name;
  final ItemCategory category;
  final int quantity;
  final int reorderAt;
  final String binLocation;

  @override
  List<Object?> get props => [sku, name, category, quantity, reorderAt, binLocation];
}

class AddCatalogItem implements UseCase<CatalogItem, AddCatalogItemParams> {
  const AddCatalogItem(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<CatalogItem>> call(AddCatalogItemParams params) {
    if (params.sku.trim().isEmpty ||
        params.name.trim().isEmpty ||
        params.binLocation.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('SKU, name, and bin location are required.')),
      );
    }
    return _repository.addItem(
      sku: params.sku.trim().toUpperCase(),
      name: params.name.trim(),
      category: params.category,
      quantity: params.quantity,
      reorderAt: params.reorderAt,
      binLocation: params.binLocation.trim(),
    );
  }
}
