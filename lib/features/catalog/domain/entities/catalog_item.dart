import 'package:equatable/equatable.dart';

enum ItemCategory { drivers, tracks, downlights, controls }

enum StockHealth { critical, lowStock, healthy }

class CatalogItem extends Equatable {
  const CatalogItem({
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
  final ItemCategory category;
  final int quantity;
  final int reorderAt;
  final int maxCapacity;
  final String binLocation;
  final double unitValue;

  StockHealth get health {
    if (quantity <= (reorderAt * 0.4).ceil()) {
      return StockHealth.critical;
    }
    if (quantity <= reorderAt) {
      return StockHealth.lowStock;
    }
    return StockHealth.healthy;
  }

  double get fillRatio {
    if (maxCapacity <= 0) return 0;
    return (quantity / maxCapacity).clamp(0.04, 1.0);
  }

  double get reorderRatio {
    if (maxCapacity <= 0) return 0.25;
    return (reorderAt / maxCapacity).clamp(0.08, 0.92);
  }

  CatalogItem copyWith({
    String? sku,
    String? name,
    ItemCategory? category,
    int? quantity,
    int? reorderAt,
    int? maxCapacity,
    String? binLocation,
    double? unitValue,
  }) {
    return CatalogItem(
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      reorderAt: reorderAt ?? this.reorderAt,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      binLocation: binLocation ?? this.binLocation,
      unitValue: unitValue ?? this.unitValue,
    );
  }

  @override
  List<Object?> get props => [
        sku,
        name,
        category,
        quantity,
        reorderAt,
        maxCapacity,
        binLocation,
        unitValue,
      ];
}
