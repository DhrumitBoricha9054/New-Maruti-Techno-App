import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

class InwardLineItemModel {
  const InwardLineItemModel({
    this.id,
    required this.itemId,
    required this.itemName,
    required this.itemWeight,
    required this.description,
    required this.mode,
    required this.qty,
    required this.remainingQty,
    required this.usedQty,
  });

  final int? id;
  final int itemId;
  final String itemName;
  final double itemWeight;
  final String description;
  final StockMode mode;
  final double qty;
  final double remainingQty;
  final double usedQty;

  factory InwardLineItemModel.fromJson(Map<String, dynamic> json) {
    final modeStr = (json['mode'] ?? 'pcs').toString().toLowerCase();
    return InwardLineItemModel(
      id: json['id'] == null ? null : _asInt(json['id']),
      itemId: _asInt(json['itemId']),
      itemName: (json['itemName'] ?? '').toString(),
      itemWeight: _asDouble(json['itemWeight']),
      description: (json['description'] ?? '').toString(),
      mode: modeStr == 'kg' ? StockMode.kg : StockMode.pcs,
      qty: _asDouble(json['qty']),
      remainingQty: _asDouble(json['remainingQty']),
      usedQty: _asDouble(json['usedQty']),
    );
  }

  InwardLineItem toEntity() {
    return InwardLineItem(
      id: id,
      itemId: itemId,
      itemName: itemName,
      itemWeight: itemWeight,
      description: description,
      mode: mode,
      qty: qty,
      remainingQty: remainingQty,
      usedQty: usedQty,
    );
  }

  static int _asInt(dynamic v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) =>
      v is double ? v : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);
}

class InwardReceiptModel {
  const InwardReceiptModel({
    required this.id,
    required this.inwardNo,
    required this.entryDate,
    required this.customerId,
    required this.customerName,
    required this.note,
    required this.status,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String inwardNo;
  final String entryDate;
  final int customerId;
  final String customerName;
  final String note;
  final InwardStatus status;
  final List<InwardLineItemModel> items;
  final String createdAt;
  final String updatedAt;

  factory InwardReceiptModel.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status'] ?? 'pending').toString().toLowerCase();
    final status = switch (statusStr) {
      'completed' => InwardStatus.completed,
      'partial' => InwardStatus.partial,
      _ => InwardStatus.pending,
    };
    final rawItems = (json['items'] as List?) ?? const [];

    return InwardReceiptModel(
      id: InwardLineItemModel._asInt(json['id']),
      inwardNo: (json['inwardNo'] ?? '').toString(),
      entryDate: (json['entryDate'] ?? '').toString(),
      customerId: InwardLineItemModel._asInt(json['customerId']),
      customerName: (json['customerName'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      status: status,
      items: rawItems
          .whereType<Map>()
          .map((e) => InwardLineItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  InwardReceipt toEntity() {
    return InwardReceipt(
      id: id,
      inwardNo: inwardNo,
      entryDate: entryDate,
      customerId: customerId,
      customerName: customerName,
      note: note,
      status: status,
      items: items.map((m) => m.toEntity()).toList(),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
