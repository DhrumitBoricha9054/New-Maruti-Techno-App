import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';

class PurchaseLineItemModel {
  const PurchaseLineItemModel({
    this.id,
    required this.itemId,
    required this.itemName,
    required this.unitFormat,
    required this.qty,
    required this.rate,
    required this.lineTotal,
  });

  final int? id;
  final int itemId;
  final String itemName;
  final String unitFormat;
  final double qty;
  final double rate;
  final double lineTotal;

  factory PurchaseLineItemModel.fromJson(Map<String, dynamic> json) {
    return PurchaseLineItemModel(
      id: json['id'] == null ? null : PurchaseOrderModel._asInt(json['id']),
      itemId: PurchaseOrderModel._asInt(json['itemId']),
      itemName: (json['itemName'] ?? '').toString(),
      unitFormat: (json['unitFormat'] ?? 'PCS').toString(),
      qty: PurchaseOrderModel._asDouble(json['qty']),
      rate: PurchaseOrderModel._asDouble(json['rate']),
      lineTotal: PurchaseOrderModel._asDouble(json['lineTotal'] ?? json['total']),
    );
  }

  PurchaseLineItem toEntity() {
    return PurchaseLineItem(
      id: id,
      itemId: itemId,
      itemName: itemName,
      unitFormat: unitFormat,
      qty: qty,
      rate: rate,
      lineTotal: lineTotal,
    );
  }
}

class PurchaseOrderModel {
  const PurchaseOrderModel({
    required this.id,
    required this.challanNo,
    required this.entryDate,
    required this.supplierId,
    required this.supplierName,
    required this.note,
    required this.gstEnabled,
    required this.gstPercent,
    required this.subtotal,
    required this.gstAmount,
    required this.grandTotal,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String challanNo;
  final String entryDate;
  final int supplierId;
  final String supplierName;
  final String note;
  final bool gstEnabled;
  final double gstPercent;
  final double subtotal;
  final double gstAmount;
  final double grandTotal;
  final List<PurchaseLineItemModel> items;
  final String createdAt;
  final String updatedAt;

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final gstRaw = json['gstEnabled'];
    final gstEnabled = gstRaw == true || gstRaw == 1 || gstRaw == '1';
    final subtotal = _asDouble(json['subtotal']);
    final gstAmount = _asDouble(json['gstAmount']);
    final grandTotal = _asDouble(json['grandTotal']);
    return PurchaseOrderModel(
      id: _asInt(json['id']),
      challanNo: (json['challanNo'] ?? '').toString(),
      entryDate: (json['entryDate'] ?? '').toString(),
      supplierId: _asInt(json['supplierId']),
      supplierName: (json['supplierName'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      gstEnabled: gstEnabled,
      gstPercent: _asDouble(json['gstPercent']),
      subtotal: subtotal,
      gstAmount: gstAmount,
      grandTotal: grandTotal > 0 ? grandTotal : subtotal + gstAmount,
      items: rawItems
          .whereType<Map>()
          .map(
            (e) => PurchaseLineItemModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  PurchaseOrder toEntity() {
    return PurchaseOrder(
      id: id,
      challanNo: challanNo,
      entryDate: entryDate,
      supplierId: supplierId,
      supplierName: supplierName,
      note: note,
      gstEnabled: gstEnabled,
      gstPercent: gstPercent,
      subtotal: subtotal,
      gstAmount: gstAmount,
      grandTotal: grandTotal,
      items: items.map((m) => m.toEntity()).toList(),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static int _asInt(dynamic v) => v is int
      ? v
      : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) => v is double
      ? v
      : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);
}
