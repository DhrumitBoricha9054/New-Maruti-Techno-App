import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

class CatalogItemModel {
  const CatalogItemModel({
    required this.id,
    required this.name,
    required this.weight,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final double weight;
  final String description;
  final String createdAt;
  final String updatedAt;

  factory CatalogItemModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawWeight = json['weight'];
    return CatalogItemModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      name: (json['name'] ?? '').toString(),
      weight: rawWeight is num
          ? rawWeight.toDouble()
          : double.tryParse(rawWeight?.toString() ?? '') ?? 0.0,
      description: (json['description'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'weight': weight,
      'description': description,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  CatalogItem toEntity() {
    return CatalogItem(
      id: id,
      name: name,
      weight: weight,
      description: description,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
