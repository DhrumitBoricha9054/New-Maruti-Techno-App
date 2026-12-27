import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

class OutwardAllocationModel {
  const OutwardAllocationModel({
    required this.inwardNo,
    required this.inwardDate,
    required this.qty,
    required this.pcs,
    required this.kg,
  });

  final String inwardNo;
  final String inwardDate;
  final double qty;
  final double pcs;
  final double kg;

  factory OutwardAllocationModel.fromJson(Map<String, dynamic> json) {
    return OutwardAllocationModel(
      inwardNo: (json['inwardNo'] ?? '').toString(),
      inwardDate: (json['inwardDate'] ?? '').toString(),
      qty: OutwardOrderModel._asDouble(json['qty']),
      pcs: OutwardOrderModel._asDouble(json['pcs']),
      kg: OutwardOrderModel._asDouble(json['kg']),
    );
  }

  OutwardAllocation toEntity() {
    return OutwardAllocation(
      inwardNo: inwardNo,
      inwardDate: inwardDate,
      qty: qty,
      pcs: pcs,
      kg: kg,
    );
  }
}

class OutwardLineItemModel {
  const OutwardLineItemModel({
    this.id,
    required this.itemId,
    required this.itemName,
    required this.itemWeight,
    required this.description,
    required this.mode,
    required this.qty,
    required this.pcsQty,
    required this.kgQty,
    this.netWeight,
    this.grossWeight,
    this.ctnCount,
    required this.allocations,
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
  final double? netWeight;
  final double? grossWeight;
  final double? ctnCount;
  final List<OutwardAllocationModel> allocations;

  factory OutwardLineItemModel.fromJson(Map<String, dynamic> json) {
    final mode = StockModeX.fromApi(json['mode']?.toString());
    final qty = OutwardOrderModel._asDouble(json['qty']);
    final pcsQty = OutwardOrderModel._asDouble(json['pcsQty']);
    final kgQty = OutwardOrderModel._asDouble(json['kgQty']);
    final rawAllocs = (json['allocations'] as List?) ?? const [];
    return OutwardLineItemModel(
      id: json['id'] == null ? null : OutwardOrderModel._asInt(json['id']),
      itemId: OutwardOrderModel._asInt(json['itemId']),
      itemName: (json['itemName'] ?? '').toString(),
      itemWeight: OutwardOrderModel._asDouble(json['itemWeight']),
      description: (json['description'] ?? '').toString(),
      mode: mode,
      qty: qty,
      pcsQty: pcsQty > 0 ? pcsQty : (mode == StockMode.both ? qty : 0.0),
      kgQty: kgQty,
      netWeight: OutwardOrderModel._asNullableDouble(json['netWeight']),
      grossWeight: OutwardOrderModel._asNullableDouble(json['grossWeight']),
      ctnCount: OutwardOrderModel._asNullableDouble(json['ctnCount']),
      allocations: rawAllocs
          .whereType<Map>()
          .map(
            (e) => OutwardAllocationModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }

  OutwardLineItem toEntity() {
    return OutwardLineItem(
      id: id,
      itemId: itemId,
      itemName: itemName,
      itemWeight: itemWeight,
      description: description,
      mode: mode,
      qty: qty,
      pcsQty: pcsQty,
      kgQty: kgQty,
      netWeight: netWeight,
      grossWeight: grossWeight,
      ctnCount: ctnCount,
      allocations: allocations.map((a) => a.toEntity()).toList(),
    );
  }
}

class OutwardOrderModel {
  const OutwardOrderModel({
    required this.id,
    required this.outwardNo,
    required this.entryDate,
    required this.customerId,
    required this.customerName,
    required this.note,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String outwardNo;
  final String entryDate;
  final int customerId;
  final String customerName;
  final String note;
  final List<OutwardLineItemModel> items;
  final String createdAt;
  final String updatedAt;

  factory OutwardOrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return OutwardOrderModel(
      id: _asInt(json['id']),
      outwardNo: (json['outwardNo'] ?? '').toString(),
      entryDate: (json['entryDate'] ?? '').toString(),
      customerId: _asInt(json['customerId']),
      customerName: (json['customerName'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      items: rawItems
          .whereType<Map>()
          .map(
            (e) => OutwardLineItemModel.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  OutwardOrder toEntity() {
    return OutwardOrder(
      id: id,
      outwardNo: outwardNo,
      entryDate: entryDate,
      customerId: customerId,
      customerName: customerName,
      note: note,
      items: items.map((m) => m.toEntity()).toList(),
      createdAt: createdAt,
      updatedAt: updatedAt,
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
