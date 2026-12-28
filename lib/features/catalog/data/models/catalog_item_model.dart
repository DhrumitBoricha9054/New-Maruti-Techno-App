import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

class CatalogItemModel {
  const CatalogItemModel({
    required this.id,
    required this.name,
    required this.itemType,
    required this.weight,
    required this.description,
    required this.process,
    required this.surfaceArea,
    required this.micron,
    this.coatingValue,
    required this.unitFormat,
    required this.stockQty,
    this.isSystem = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final ItemType itemType;
  final double weight;
  final String description;
  final String process;
  final String surfaceArea;
  final String micron;
  final double? coatingValue;
  final String unitFormat;
  final double stockQty;
  final bool isSystem;
  final String createdAt;
  final String updatedAt;

  factory CatalogItemModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawWeight = json['weight'];
    final rawStock = json['stockQty'];
    final rawCoating = json['coatingValue'];
    final rawSystem = json['isSystem'];
    final unitStr = (json['unitFormat'] ?? 'PCS').toString().trim();
    return CatalogItemModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      name: (json['name'] ?? '').toString(),
      itemType: ItemTypeX.fromApi(json['itemType']?.toString()),
      weight: rawWeight is num
          ? rawWeight.toDouble()
          : double.tryParse(rawWeight?.toString() ?? '') ?? 0.0,
      description: (json['description'] ?? '').toString(),
      process: (json['process'] ?? '').toString(),
      surfaceArea: (json['surfaceArea'] ?? '').toString(),
      micron: (json['micron'] ?? '').toString(),
      coatingValue: rawCoating == null
          ? null
          : (rawCoating is num
              ? rawCoating.toDouble()
              : double.tryParse(rawCoating.toString())),
      unitFormat: unitStr.isEmpty ? 'PCS' : unitStr.toUpperCase(),
      stockQty: rawStock is num
          ? rawStock.toDouble()
          : double.tryParse(rawStock?.toString() ?? '') ?? 0.0,
      isSystem: rawSystem == true || rawSystem == 1 || rawSystem == '1',
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'itemType': itemType.apiValue,
      'weight': weight,
      'description': description,
      'process': process,
      'surfaceArea': surfaceArea,
      'micron': micron,
      'coatingValue': coatingValue,
      'unitFormat': unitFormat,
      'stockQty': stockQty,
      'isSystem': isSystem,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  CatalogItem toEntity() {
    return CatalogItem(
      id: id,
      name: name,
      itemType: itemType,
      weight: weight,
      description: description,
      process: process,
      surfaceArea: surfaceArea,
      micron: micron,
      coatingValue: coatingValue,
      unitFormat: unitFormat,
      stockQty: stockQty,
      isSystem: isSystem,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
