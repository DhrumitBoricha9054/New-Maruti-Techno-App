import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';

class InventoryStockItemModel {
  const InventoryStockItemModel({
    required this.id,
    required this.name,
    required this.itemType,
    required this.unitFormat,
    required this.stockQty,
    required this.txCount,
    required this.lastMovedAt,
  });

  final int id;
  final String name;
  final ItemType itemType;
  final String unitFormat;
  final double stockQty;
  final int txCount;
  final String lastMovedAt;

  factory InventoryStockItemModel.fromJson(Map<String, dynamic> json) {
    return InventoryStockItemModel(
      id: _asInt(json['id'] ?? json['itemId']),
      name: (json['name'] ?? json['itemName'] ?? '').toString(),
      itemType: ItemTypeX.fromApi(json['itemType']?.toString()),
      unitFormat: (json['unitFormat'] ?? 'PCS').toString(),
      stockQty: _asDouble(json['stockQty']),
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
