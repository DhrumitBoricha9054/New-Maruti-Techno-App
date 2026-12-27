import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

enum PartyType { customer, supplier }

extension PartyTypeX on PartyType {
  String get apiValue => name;

  String get label => this == PartyType.supplier ? 'Supplier' : 'Customer';

  static PartyType fromApi(String? value) {
    return (value ?? '').trim().toLowerCase() == 'supplier'
        ? PartyType.supplier
        : PartyType.customer;
  }
}

/// Party entity (customer or supplier) with assigned items from `/api/customers`.
class Customer extends Equatable {
  const Customer({
    required this.id,
    required this.name,
    this.partyType = PartyType.customer,
    this.phone = '',
    this.email = '',
    this.items = const [],
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final PartyType partyType;
  final String phone;
  final String email;
  final List<CatalogItem> items;
  final String createdAt;
  final String updatedAt;

  bool get isSupplier => partyType == PartyType.supplier;

  @override
  List<Object?> get props =>
      [id, name, partyType, phone, email, items, createdAt, updatedAt];
}
