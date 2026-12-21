import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

class CatalogItemModel {
  const CatalogItemModel({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.reorderAt,
    required this.maxCapacity,
    required this.binLocation,
    required this.unitValue,
  });

  final String sku;
  final String name;
  final String category;
  final int quantity;
  final int reorderAt;
  final int maxCapacity;
  final String binLocation;
  final double unitValue;

  factory CatalogItemModel.fromJson(Map<String, dynamic> json) {
    return CatalogItemModel(
      sku: json['sku'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      quantity: json['quantity'] as int,
      reorderAt: json['reorderAt'] as int,
      maxCapacity: json['maxCapacity'] as int,
      binLocation: json['binLocation'] as String,
      unitValue: (json['unitValue'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sku': sku,
      'name': name,
      'category': category,
      'quantity': quantity,
      'reorderAt': reorderAt,
      'maxCapacity': maxCapacity,
      'binLocation': binLocation,
      'unitValue': unitValue,
    };
  }

  CatalogItem toEntity() {
    return CatalogItem(
      sku: sku,
      name: name,
      category: switch (category) {
        'drivers' => ItemCategory.drivers,
        'tracks' => ItemCategory.tracks,
        'downlights' => ItemCategory.downlights,
        _ => ItemCategory.controls,
      },
      quantity: quantity,
      reorderAt: reorderAt,
      maxCapacity: maxCapacity,
      binLocation: binLocation,
      unitValue: unitValue,
    );
  }
}
