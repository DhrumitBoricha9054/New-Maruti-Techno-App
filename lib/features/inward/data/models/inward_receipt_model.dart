import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

class InwardReceiptModel {
  const InwardReceiptModel({
    required this.id,
    required this.supplierName,
    required this.itemName,
    required this.quantity,
    required this.status,
    required this.dock,
    required this.timestamp,
  });

  final String id;
  final String supplierName;
  final String itemName;
  final int quantity;
  final String status;
  final String dock;
  final String timestamp;

  factory InwardReceiptModel.fromJson(Map<String, dynamic> json) {
    return InwardReceiptModel(
      id: json['id'] as String,
      supplierName: json['supplierName'] as String,
      itemName: json['itemName'] as String,
      quantity: json['quantity'] as int,
      status: json['status'] as String,
      dock: json['dock'] as String,
      timestamp: json['timestamp'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierName': supplierName,
      'itemName': itemName,
      'quantity': quantity,
      'status': status,
      'dock': dock,
      'timestamp': timestamp,
    };
  }

  InwardReceipt toEntity() {
    return InwardReceipt(
      id: id,
      supplierName: supplierName,
      itemName: itemName,
      quantity: quantity,
      status: status == 'pendingQc' ? InwardStatus.pendingQc : InwardStatus.received,
      dock: dock,
      timestamp: DateTime.parse(timestamp),
    );
  }
}
