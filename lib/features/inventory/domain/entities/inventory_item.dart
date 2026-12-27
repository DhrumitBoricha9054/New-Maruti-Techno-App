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
    this.txCount = 0,
    this.lastMovedAt = '',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final String unitFormat;
  final double stockQty;
  final int txCount;
  final String lastMovedAt;

  String get formattedStock =>
      '${StockModeX.formatDecimal(stockQty)} $unitFormat';

  @override
  List<Object?> get props => [
        id,
        name,
        itemType,
        unitFormat,
        stockQty,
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
