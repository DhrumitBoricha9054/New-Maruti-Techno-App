import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

class OutwardAllocationModel {
  const OutwardAllocationModel({
    required this.inwardNo,
    this.referenceNo = '',
    required this.inwardDate,
    required this.qty,
    required this.pcs,
    required this.kg,
  });

  final String inwardNo;
  final String referenceNo;
  final String inwardDate;
  final double qty;
  final double pcs;
  final double kg;

  factory OutwardAllocationModel.fromJson(Map<String, dynamic> json) {
    return OutwardAllocationModel(
      inwardNo: (json['inwardNo'] ?? '').toString(),
      referenceNo: (json['referenceNo'] ?? '').toString(),
      inwardDate: (json['inwardDate'] ?? '').toString(),
      qty: OutwardOrderModel._asDouble(json['qty']),
      pcs: OutwardOrderModel._asDouble(json['pcs']),
      kg: OutwardOrderModel._asDouble(json['kg']),
    );
  }

  OutwardAllocation toEntity() {
    return OutwardAllocation(
      inwardNo: inwardNo,
      referenceNo: referenceNo,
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
    final rawQty = OutwardOrderModel._asDouble(json['qty']);
    final rawPcsQty = OutwardOrderModel._asDouble(json['pcsQty']);
    final kgQty = OutwardOrderModel._asDouble(json['kgQty']);
    final rawAllocs = (json['allocations'] as List?) ?? const [];
    final pcsQty = rawPcsQty > 0
        ? rawPcsQty
        : (mode == StockMode.both ? rawQty : 0.0);
    final qty = rawQty > 0 ? rawQty : (rawPcsQty > 0 ? rawPcsQty : kgQty);
    return OutwardLineItemModel(
      id: json['id'] == null ? null : OutwardOrderModel._asInt(json['id']),
      itemId: OutwardOrderModel._asInt(json['itemId']),
      itemName: (json['itemName'] ?? '').toString(),
      itemWeight: OutwardOrderModel._asDouble(json['itemWeight']),
      description: (json['description'] ?? '').toString(),
      mode: mode,
      qty: qty,
      pcsQty: pcsQty,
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

class OutwardMetalConsumptionModel {
  const OutwardMetalConsumptionModel({
    this.id,
    this.outwardId,
    this.outwardItemId,
    required this.customerItemId,
    required this.supplierItemId,
    required this.itemName,
    this.unitFormat = 'KG',
    this.process = '',
    this.pcsDispatched = 0.0,
    this.coatingValueUsed = 0.0,
    required this.qtyKg,
    this.rate = 0.0,
    this.costAmount = 0.0,
    this.isShortage = false,
  });

  final int? id;
  final int? outwardId;
  final int? outwardItemId;
  final int customerItemId;
  final int supplierItemId;
  final String itemName;
  final String unitFormat;
  final String process;
  final double pcsDispatched;
  final double coatingValueUsed;
  final double qtyKg;
  final double rate;
  final double costAmount;
  final bool isShortage;

  factory OutwardMetalConsumptionModel.fromJson(Map<String, dynamic> json) {
    final supplierMap = json['supplierItem'];
    final resolvedName = (json['itemName'] ??
            (supplierMap is Map ? supplierMap['name'] : null) ??
            '')
        .toString();
    final resolvedUnit = (json['unitFormat'] ??
            (supplierMap is Map ? supplierMap['unitFormat'] : null) ??
            'KG')
        .toString();
    return OutwardMetalConsumptionModel(
      id: json['id'] == null ? null : OutwardOrderModel._asInt(json['id']),
      outwardId: json['outwardId'] == null
          ? null
          : OutwardOrderModel._asInt(json['outwardId']),
      outwardItemId: json['outwardItemId'] == null
          ? null
          : OutwardOrderModel._asInt(json['outwardItemId']),
      customerItemId: OutwardOrderModel._asInt(json['customerItemId']),
      supplierItemId: OutwardOrderModel._asInt(json['supplierItemId']),
      itemName: resolvedName,
      unitFormat: resolvedUnit,
      process: (json['process'] ?? '').toString(),
      pcsDispatched: OutwardOrderModel._asDouble(json['pcsDispatched']),
      coatingValueUsed: OutwardOrderModel._asDouble(json['coatingValueUsed']),
      qtyKg: OutwardOrderModel._asDouble(json['qtyKg']),
      rate: OutwardOrderModel._asDouble(json['rate']),
      costAmount: OutwardOrderModel._asDouble(json['costAmount']),
      isShortage: json['isShortage'] == true,
    );
  }

  OutwardMetalConsumption toEntity() {
    return OutwardMetalConsumption(
      id: id,
      outwardId: outwardId,
      outwardItemId: outwardItemId,
      customerItemId: customerItemId,
      supplierItemId: supplierItemId,
      itemName: itemName,
      unitFormat: unitFormat,
      process: process,
      pcsDispatched: pcsDispatched,
      coatingValueUsed: coatingValueUsed,
      qtyKg: qtyKg,
      rate: rate,
      costAmount: costAmount,
      isShortage: isShortage,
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
    this.metalConsumptions = const [],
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
  final List<OutwardMetalConsumptionModel> metalConsumptions;
  final String createdAt;
  final String updatedAt;

  factory OutwardOrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final rawMetals = (json['metalConsumptions'] as List?) ?? const [];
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
      metalConsumptions: rawMetals
          .whereType<Map>()
          .map(
            (e) => OutwardMetalConsumptionModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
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
      metalConsumptions: metalConsumptions.map((m) => m.toEntity()).toList(),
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
