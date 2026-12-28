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

/// Plating process option loaded from `GET /api/items/processes`.
class PlatingProcessOption extends Equatable {
  const PlatingProcessOption({
    required this.value,
    required this.label,
    this.density,
  });

  final String value;
  final String label;
  final double? density;

  @override
  List<Object?> get props => [value, label, density];
}

const List<PlatingProcessOption> kDefaultPlatingProcesses = [
  PlatingProcessOption(value: 'Washing and Nitrick', label: 'Washing and Nitric'),
  PlatingProcessOption(value: 'Nickel plating', label: 'Nickel Plating', density: 9.0),
  PlatingProcessOption(value: 'Copper plating', label: 'Copper Plating', density: 9.0),
  PlatingProcessOption(value: 'Tin plating', label: 'Tin Plating', density: 9.5),
  PlatingProcessOption(value: 'Silver Plating', label: 'Silver Plating', density: 10.5),
  PlatingProcessOption(value: 'ZincNickel Plating', label: 'ZincNickel Plating'),
  PlatingProcessOption(value: 'Beral Nickel', label: 'Barrel Nickel Plating'),
  PlatingProcessOption(value: 'Beral Tin', label: 'Barrel Tin Plating'),
  PlatingProcessOption(value: 'Beral Silver', label: 'Barrel Silver Plating'),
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
    this.coatingValue,
    this.unitFormat = 'PCS',
    this.stockQty = 0.0,
    this.isSystem = false,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final double weight;
  final String description;

  /// Plating specs (Customer items only; process required, area & micron optional).
  final String process;
  final String surfaceArea;
  final String micron;
  final double? coatingValue;

  /// Purchase / Inventory tracking fields (Supplier items only).
  final String unitFormat;
  final double stockQty;
  final bool isSystem;

  final String createdAt;
  final String updatedAt;

  bool get isSupplier => itemType == ItemType.supplier;

  String get formattedWeight {
    if (isSupplier) {
      return weight > 0 ? '${weight.toStringAsFixed(3)} kg' : '0.000 kg';
    }
    if (weight <= 0) return '0 gm';
    final formatted = (weight - weight.roundToDouble()).abs() < 0.0005
        ? weight.round().toString()
        : weight.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$formatted gm';
  }

  String get formattedCoatingValue => coatingValue != null
      ? '${coatingValue!.toStringAsFixed(6)} g/pcs'
      : 'Not available';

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
    double? coatingValue,
    String? unitFormat,
    double? stockQty,
    bool? isSystem,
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
      coatingValue: coatingValue ?? this.coatingValue,
      unitFormat: unitFormat ?? this.unitFormat,
      stockQty: stockQty ?? this.stockQty,
      isSystem: isSystem ?? this.isSystem,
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
        coatingValue,
        unitFormat,
        stockQty,
        isSystem,
        createdAt,
        updatedAt,
      ];
}
