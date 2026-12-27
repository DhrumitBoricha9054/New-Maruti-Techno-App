import 'package:equatable/equatable.dart';

enum ItemType { customer, supplier }

extension ItemTypeX on ItemType {
  String get apiValue => name;

  String get label => this == ItemType.supplier ? 'Supplier' : 'Customer';

  static ItemType fromApi(String? value) {
    return (value ?? '').trim().toLowerCase() == 'supplier'
        ? ItemType.supplier
        : ItemType.customer;
  }
}

/// Allowed unit formats for supplier / purchase items from Item Master.
const List<String> kSupplierUnitFormats = [
  'PCS',
  'KG',
  'GM',
  'LTR',
  'ML',
  'MTR',
  'BOX',
  'SET',
  'NOS',
  'PAIR',
  'DRUM',
  'BAG',
];

/// Warehouse catalog item aligned with `/api/items`.
class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.name,
    this.itemType = ItemType.customer,
    this.weight = 0.0,
    this.description = '',
    this.process = '',
    this.surfaceArea = '',
    this.micron = '',
    this.unitFormat = 'PCS',
    this.stockQty = 0.0,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final double weight;
  final String description;

  /// Plating specs (Customer items only per 25 Dec spec).
  final String process;
  final String surfaceArea;
  final String micron;

  /// Purchase / Inventory tracking fields (Supplier items only).
  final String unitFormat;
  final double stockQty;

  final String createdAt;
  final String updatedAt;

  bool get isSupplier => itemType == ItemType.supplier;

  String get formattedWeight =>
      weight > 0 ? '${weight.toStringAsFixed(3)} kg' : '0.000 kg';

  String get formattedStockQty {
    final formatted = (stockQty - stockQty.roundToDouble()).abs() < 0.0005
        ? stockQty.round().toString()
        : stockQty.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$formatted $unitFormat';
  }

  CatalogItem copyWith({
    int? id,
    String? name,
    ItemType? itemType,
    double? weight,
    String? description,
    String? process,
    String? surfaceArea,
    String? micron,
    String? unitFormat,
    double? stockQty,
    String? createdAt,
    String? updatedAt,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      itemType: itemType ?? this.itemType,
      weight: weight ?? this.weight,
      description: description ?? this.description,
      process: process ?? this.process,
      surfaceArea: surfaceArea ?? this.surfaceArea,
      micron: micron ?? this.micron,
      unitFormat: unitFormat ?? this.unitFormat,
      stockQty: stockQty ?? this.stockQty,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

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
        stockQty,
        createdAt,
        updatedAt,
      ];
}
