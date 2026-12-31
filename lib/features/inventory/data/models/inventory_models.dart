import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';

class InventoryStockItemModel {
  const InventoryStockItemModel({
    required this.id,
    required this.name,
    required this.itemType,
    required this.unitFormat,
    required this.stockQty,
    this.isSystem = false,
    required this.txCount,
    required this.lastMovedAt,
  });

  final int id;
  final String name;
  final ItemType itemType;
  final String unitFormat;
  final double stockQty;
  final bool isSystem;
  final int txCount;
  final String lastMovedAt;

  factory InventoryStockItemModel.fromJson(Map<String, dynamic> json) {
    final rawSys = json['isSystem'] ?? json['is_system'];
    final isSys = rawSys == true || rawSys == 1 || rawSys?.toString() == 'true';
    return InventoryStockItemModel(
      id: _asInt(json['id'] ?? json['itemId']),
      name: (json['name'] ?? json['itemName'] ?? '').toString(),
      itemType: ItemTypeX.fromApi(json['itemType']?.toString()),
      unitFormat: (json['unitFormat'] ?? 'PCS').toString(),
      stockQty: _asDouble(json['stockQty']),
      isSystem: isSys,
      txCount: _asInt(json['txCount']),
      lastMovedAt: (json['lastMovedAt'] ?? '').toString(),
    );
  }

  InventoryStockItem toEntity() {
    return InventoryStockItem(
      id: id,
      name: name,
      itemType: itemType,
      unitFormat: unitFormat,
      stockQty: stockQty,
      isSystem: isSystem,
      txCount: txCount,
      lastMovedAt: lastMovedAt,
    );
  }

  static int _asInt(dynamic v) => v is int
      ? v
      : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) => v is double
      ? v
      : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);
}

class InventoryHistoryEntryModel {
  const InventoryHistoryEntryModel({
    required this.id,
    required this.actionType,
    required this.qtyChange,
    required this.balanceAfter,
    required this.refLabel,
    required this.note,
    required this.fullName,
    required this.createdAt,
  });

  final int id;
  final String actionType;
  final double qtyChange;
  final double balanceAfter;
  final String refLabel;
  final String note;
  final String fullName;
  final String createdAt;

  factory InventoryHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    return InventoryHistoryEntryModel(
      id: InventoryStockItemModel._asInt(json['id']),
      actionType: (json['actionType'] ?? json['action_type'] ?? '').toString(),
      qtyChange: InventoryStockItemModel._asDouble(
        json['qtyChange'] ?? json['qty_change'],
      ),
      balanceAfter: InventoryStockItemModel._asDouble(
        json['balanceAfter'] ?? json['balance_after'],
      ),
      refLabel: (json['refLabel'] ?? json['ref_label'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
    );
  }

  InventoryHistoryEntry toEntity() {
    return InventoryHistoryEntry(
      id: id,
      actionType: actionType,
      qtyChange: qtyChange,
      balanceAfter: balanceAfter,
      refLabel: refLabel,
      note: note,
      fullName: fullName,
      createdAt: createdAt,
    );
  }
}

class InventoryStockBatchModel {
  const InventoryStockBatchModel({
    required this.id,
    this.piId,
    required this.challanNo,
    required this.entryDate,
    required this.supplierName,
    required this.initialQty,
    required this.remainingQty,
    required this.rate,
    required this.unitFormat,
  });

  final int id;
  final int? piId;
  final String challanNo;
  final String entryDate;
  final String supplierName;
  final double initialQty;
  final double remainingQty;
  final double rate;
  final String unitFormat;

  factory InventoryStockBatchModel.fromJson(Map<String, dynamic> json) {
    return InventoryStockBatchModel(
      id: InventoryStockItemModel._asInt(json['id']),
      piId: json['piId'] == null && json['pi_id'] == null
          ? null
          : InventoryStockItemModel._asInt(json['piId'] ?? json['pi_id']),
      challanNo: (json['challanNo'] ??
              json['challan_no'] ??
              json['batchNo'] ??
              json['piNo'] ??
              '')
          .toString(),
      entryDate: (json['entryDate'] ??
              json['entry_date'] ??
              json['createdAt'] ??
              json['created_at'] ??
              '')
          .toString(),
      supplierName:
          (json['supplierName'] ?? json['supplier_name'] ?? '').toString(),
      initialQty: InventoryStockItemModel._asDouble(
        json['initialQty'] ??
            json['initial_qty'] ??
            json['purchasedQty'] ??
            json['qty'],
      ),
      remainingQty: InventoryStockItemModel._asDouble(
        json['remainingQty'] ??
            json['remaining_qty'] ??
            json['availableQty'] ??
            json['balanceQty'] ??
            json['balance'],
      ),
      rate: InventoryStockItemModel._asDouble(json['rate']),
      unitFormat: (json['unitFormat'] ?? json['unit_format'] ?? 'KG').toString(),
    );
  }

  InventoryStockBatch toEntity() {
    return InventoryStockBatch(
      id: id,
      piId: piId,
      challanNo: challanNo,
      entryDate: entryDate,
      supplierName: supplierName,
      initialQty: initialQty,
      remainingQty: remainingQty,
      rate: rate,
      unitFormat: unitFormat,
    );
  }
}

class InventoryStockHistoryDetailModel {
  const InventoryStockHistoryDetailModel({
    required this.history,
    required this.batches,
    this.dateWiseUsage = const [],
    this.dateWiseTotal = const DateWiseUsageTotal(),
  });

  final List<InventoryHistoryEntryModel> history;
  final List<InventoryStockBatchModel> batches;
  final List<DateWiseUsageItem> dateWiseUsage;
  final DateWiseUsageTotal dateWiseTotal;

  InventoryStockHistoryDetail toEntity() {
    return InventoryStockHistoryDetail(
      history: history.map((e) => e.toEntity()).toList(),
      batches: batches.map((e) => e.toEntity()).toList(),
      dateWiseUsage: dateWiseUsage,
      dateWiseTotal: dateWiseTotal,
    );
  }
}
