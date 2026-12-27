import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';

class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    required this.partyType,
    required this.phone,
    required this.email,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final PartyType partyType;
  final String phone;
  final String email;
  final List<CatalogItemModel> items;
  final String createdAt;
  final String updatedAt;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawItems = (json['items'] as List?) ?? const [];
    return CustomerModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      name: (json['name'] ?? '').toString(),
      partyType: PartyTypeX.fromApi(json['partyType']?.toString()),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      items: rawItems
          .whereType<Map>()
          .map((e) => CatalogItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Customer toEntity() {
    return Customer(
      id: id,
      name: name,
      partyType: partyType,
      phone: phone,
      email: email,
      items: items.map((m) => m.toEntity()).toList(),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
