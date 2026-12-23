import 'package:equatable/equatable.dart';

/// Warehouse catalog item aligned with `/api/items`.
class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.name,
    this.weight = 0.0,
    this.description = '',
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final double weight;
  final String description;
  final String createdAt;
  final String updatedAt;

  String get formattedWeight =>
      weight > 0 ? '${weight.toStringAsFixed(3)} kg' : '0.000 kg';

  CatalogItem copyWith({
    int? id,
    String? name,
    double? weight,
    String? description,
    String? createdAt,
    String? updatedAt,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      weight: weight ?? this.weight,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        weight,
        description,
        createdAt,
        updatedAt,
      ];
}
