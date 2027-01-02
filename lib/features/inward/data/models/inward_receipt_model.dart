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
    required this.pcsQty,
    required this.kgQty,
    required this.remainingQty,
    required this.remainingPcs,
    required this.remainingKg,
    required this.usedQty,
    this.netWeight,
    this.grossWeight,
    this.ctnCount,
  });

  final int? id;
  final int itemId;
  final String itemName;
  final double itemWeight;
  final String description;
  final StockMode mode;
  final double qty;
  final double pcsQty;
  final double kgQty;
  final double remainingQty;
  final double remainingPcs;
  final double remainingKg;
  final double usedQty;
  final double? netWeight;
  final double? grossWeight;
  final double? ctnCount;

  factory InwardLineItemModel.fromJson(Map<String, dynamic> json) {
    final mode = StockModeX.fromApi(json['mode']?.toString());
    final rawQty = _asDouble(json['qty']);
    final rawPcsQty = _asDouble(json['pcsQty']);
    final kgQty = _asDouble(json['kgQty']);
    final remQty = _asDouble(json['remainingQty']);
    final pcsQty = rawPcsQty > 0
        ? rawPcsQty
        : (mode == StockMode.both ? rawQty : 0.0);
    final qty = rawQty > 0 ? rawQty : (rawPcsQty > 0 ? rawPcsQty : kgQty);
    return InwardLineItemModel(
      id: json['id'] == null ? null : _asInt(json['id']),
      itemId: _asInt(json['itemId']),
      itemName: (json['itemName'] ?? '').toString(),
      itemWeight: _asDouble(json['itemWeight']),
      description: (json['description'] ?? '').toString(),
      mode: mode,
      qty: qty,
      pcsQty: pcsQty,
      kgQty: kgQty,
      remainingQty: remQty,
      remainingPcs: _asDouble(json['remainingPcs']),
      remainingKg: _asDouble(json['remainingKg']),
      usedQty: _asDouble(json['usedQty']),
      netWeight: _asNullableDouble(json['netWeight']),
      grossWeight: _asNullableDouble(json['grossWeight']),
      ctnCount: _asNullableDouble(json['ctnCount']),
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
      pcsQty: pcsQty,
      kgQty: kgQty,
      remainingQty: remainingQty,
      remainingPcs: remainingPcs,
      remainingKg: remainingKg,
      usedQty: usedQty,
      netWeight: netWeight,
      grossWeight: grossWeight,
      ctnCount: ctnCount,
    );
  }

  static int _asInt(dynamic v) =>
      v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) =>
      v is double ? v : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);

  static double? _asNullableDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }
}

class InwardReceiptModel {
  const InwardReceiptModel({
    required this.id,
    required this.inwardNo,
    this.referenceNo = '',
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
  final String referenceNo;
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
      referenceNo: (json['referenceNo'] ?? '').toString(),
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
      referenceNo: referenceNo,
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
