import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

/// Customer entity with assigned plating items from `/api/customers`.
class Customer extends Equatable {
  const Customer({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.items = const [],
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final String phone;
  final String email;
  final List<CatalogItem> items;
  final String createdAt;
  final String updatedAt;

  @override
  List<Object?> get props => [id, name, phone, email, items, createdAt, updatedAt];
}
