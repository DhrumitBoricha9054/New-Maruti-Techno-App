import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

class InventoryStockItem extends Equatable {
  const InventoryStockItem({
    required this.id,
    required this.name,
    required this.itemType,
    required this.unitFormat,
    required this.stockQty,
    this.isSystem = false,
    this.txCount = 0,
    this.lastMovedAt = '',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final String unitFormat;
  final double stockQty;
  final bool isSystem;
  final int txCount;
  final String lastMovedAt;

  String get formattedStock =>
      '${StockModeX.formatDecimal(stockQty)} $unitFormat';

  String get formattedStockGrams {
    final gm = stockQty * 1000.0;
    return '${gm == gm.roundToDouble() ? gm.toInt() : gm.toStringAsFixed(2)} gm';
  }

  @override
  List<Object?> get props => [
        id,
        name,
        itemType,
        unitFormat,
        stockQty,
        isSystem,
        txCount,
        lastMovedAt,
      ];
}

class InventoryHistoryEntry extends Equatable {
  const InventoryHistoryEntry({
    required this.id,
    required this.actionType,
    required this.qtyChange,
    required this.balanceAfter,
    this.refLabel = '',
    this.note = '',
    this.fullName = '',
    this.createdAt = '',
  });

  final int id;
  final String actionType;
  final double qtyChange;
  final double balanceAfter;
  final String refLabel;
  final String note;
  final String fullName;
  final String createdAt;

  String get actionLabel => switch (actionType) {
        'pi_add' => 'PI Add',
        'pi_edit' => 'PI Edit',
        'pi_delete' => 'PI Delete',
        'manual_add' => 'Manual +',
        'manual_minus' => 'Manual -',
        _ => actionType,
      };

  @override
  List<Object?> get props => [
        id,
        actionType,
        qtyChange,
        balanceAfter,
        refLabel,
        note,
        fullName,
        createdAt,
      ];
}

class InventoryStockBatch extends Equatable {
  const InventoryStockBatch({
    required this.id,
    this.piId,
    this.challanNo = '',
    this.entryDate = '',
    this.supplierName = '',
    this.initialQty = 0.0,
    this.remainingQty = 0.0,
    this.rate = 0.0,
    this.unitFormat = 'KG',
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

  @override
  List<Object?> get props => [
        id,
        piId,
        challanNo,
        entryDate,
        supplierName,
        initialQty,
        remainingQty,
        rate,
        unitFormat,
      ];
}

class DateWiseUsageItem extends Equatable {
  const DateWiseUsageItem({
    required this.date,
    this.totalUsedKg = 0.0,
    this.totalUsedGm = 0.0,
  });

  final String date;
  final double totalUsedKg;
  final double totalUsedGm;

  @override
  List<Object?> get props => [date, totalUsedKg, totalUsedGm];
}

class DateWiseUsageTotal extends Equatable {
  const DateWiseUsageTotal({
    this.from = '',
    this.to = '',
    this.totalUsedKg = 0.0,
    this.totalUsedGm = 0.0,
  });

  final String from;
  final String to;
  final double totalUsedKg;
  final double totalUsedGm;

  @override
  List<Object?> get props => [from, to, totalUsedKg, totalUsedGm];
}

class InventoryStockHistoryDetail extends Equatable {
  const InventoryStockHistoryDetail({
    required this.history,
    this.batches = const [],
    this.dateWiseUsage = const [],
    this.dateWiseTotal = const DateWiseUsageTotal(),
  });

  final List<InventoryHistoryEntry> history;
  final List<InventoryStockBatch> batches;
  final List<DateWiseUsageItem> dateWiseUsage;
  final DateWiseUsageTotal dateWiseTotal;

  @override
  List<Object?> get props => [history, batches, dateWiseUsage, dateWiseTotal];
}
