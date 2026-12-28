import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';

class GetCatalogItems implements UseCase<List<CatalogItem>, String?> {
  const GetCatalogItems(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<List<CatalogItem>>> call([String? search]) {
    return _repository.getItems(search: search);
  }
}

class GetPlatingProcesses
    implements UseCase<List<PlatingProcessOption>, NoParams> {
  const GetPlatingProcesses(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<List<PlatingProcessOption>>> call([
    NoParams params = const NoParams(),
  ]) {
    return _repository.getPlatingProcesses();
  }
}

class CreateCatalogItemParams extends Equatable {
  const CreateCatalogItemParams({
    required this.name,
    this.itemType = ItemType.customer,
    this.weight = 0.0,
    this.description = '',
    this.process = '',
    this.surfaceArea = '',
    this.micron = '',
    this.unitFormat = 'PCS',
  });

  final String name;
  final ItemType itemType;
  final double weight;
  final String description;
  final String process;
  final String surfaceArea;
  final String micron;
  final String unitFormat;

  @override
  List<Object?> get props => [
        name,
        itemType,
        weight,
        description,
        process,
        surfaceArea,
        micron,
        unitFormat,
      ];
}

class CreateCatalogItem
    implements UseCase<CatalogItem, CreateCatalogItemParams> {
  const CreateCatalogItem(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<CatalogItem>> call(CreateCatalogItemParams params) {
    final trimmedName = params.name.trim();
    final trimmedDesc = params.description.trim();
    if (trimmedName.isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Item name is required.')),
      );
    }
    if (params.weight < 0) {
      return Future.value(
        const FailureResult(ValidationFailure('Weight cannot be negative.')),
      );
    }
    if (trimmedDesc.length > 1000) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Description cannot exceed 1000 characters.'),
        ),
      );
    }
    return _repository.createItem(
      name: trimmedName,
      itemType: params.itemType,
      weight: double.parse(params.weight.toStringAsFixed(3)),
      description: trimmedDesc,
      process: params.process.trim(),
      surfaceArea: params.surfaceArea.trim(),
      micron: params.micron.trim(),
      unitFormat: params.unitFormat.trim().isEmpty
          ? 'PCS'
          : params.unitFormat.trim().toUpperCase(),
    );
  }
}

class UpdateCatalogItemParams extends Equatable {
  const UpdateCatalogItemParams({
    required this.id,
    required this.name,
    this.itemType = ItemType.customer,
    this.weight = 0.0,
    this.description = '',
    this.process = '',
    this.surfaceArea = '',
    this.micron = '',
    this.unitFormat = 'PCS',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final double weight;
  final String description;
  final String process;
  final String surfaceArea;
  final String micron;
  final String unitFormat;

  @override
  List<Object?> get props => [
        id,
        name,
        itemType,
        weight,
        description,
        process,
        surfaceArea,
        micron,
        unitFormat,
      ];
}

class UpdateCatalogItem
    implements UseCase<CatalogItem, UpdateCatalogItemParams> {
  const UpdateCatalogItem(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<CatalogItem>> call(UpdateCatalogItemParams params) {
    final trimmedName = params.name.trim();
    final trimmedDesc = params.description.trim();
    if (trimmedName.isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Item name is required.')),
      );
    }
    if (params.weight < 0) {
      return Future.value(
        const FailureResult(ValidationFailure('Weight cannot be negative.')),
      );
    }
    if (trimmedDesc.length > 1000) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Description cannot exceed 1000 characters.'),
        ),
      );
    }
    return _repository.updateItem(
      id: params.id,
      name: trimmedName,
      itemType: params.itemType,
      weight: double.parse(params.weight.toStringAsFixed(3)),
      description: trimmedDesc,
      process: params.process.trim(),
      surfaceArea: params.surfaceArea.trim(),
      micron: params.micron.trim(),
      unitFormat: params.unitFormat.trim().isEmpty
          ? 'PCS'
          : params.unitFormat.trim().toUpperCase(),
    );
  }
}

class DeleteCatalogItem implements UseCase<void, int> {
  const DeleteCatalogItem(this._repository);

  final CatalogRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deleteItem(id);
  }
}
