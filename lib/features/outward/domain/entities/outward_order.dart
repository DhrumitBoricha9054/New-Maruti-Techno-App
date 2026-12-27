import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';

class OutwardAllocation extends Equatable {
  const OutwardAllocation({
    required this.inwardNo,
    required this.inwardDate,
    required this.qty,
    this.pcs = 0.0,
    this.kg = 0.0,
  });

  final String inwardNo;
  final String inwardDate;
  final double qty;
  final double pcs;
  final double kg;

  String formattedForMode(StockMode mode) {
    if (mode == StockMode.both) {
      return '${StockModeX.formatDecimal(pcs)} PCS / ${kg.toStringAsFixed(3)} KG';
    }
    return '${mode.formatQty(qty)} ${mode.label}';
  }

  @override
  List<Object?> get props => [inwardNo, inwardDate, qty, pcs, kg];
}

class OutwardLineItem extends Equatable {
  const OutwardLineItem({
    this.id,
    required this.itemId,
    this.itemName = '',
    this.itemWeight = 0.0,
    this.description = '',
    required this.mode,
    required this.qty,
    this.pcsQty = 0.0,
    this.kgQty = 0.0,
    this.netWeight,
    this.grossWeight,
    this.ctnCount,
    this.allocations = const [],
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
  final List<OutwardAllocation> allocations;

  String get formattedQty {
    if (mode == StockMode.both) {
      return '${StockModeX.formatDecimal(pcsQty)} PCS / ${kgQty.toStringAsFixed(3)} KG';
    }
    return '${mode.formatQty(qty)} ${mode.label}';
  }

  @override
  List<Object?> get props => [
        id,
        itemId,
        itemName,
        itemWeight,
        description,
        mode,
        qty,
        pcsQty,
        kgQty,
        netWeight,
        grossWeight,
        ctnCount,
        allocations,
      ];
}

class AvailableCustomerStock extends Equatable {
  const AvailableCustomerStock({
    required this.itemId,
    required this.pcs,
    required this.kg,
    this.bothPcs = 0.0,
    this.bothKg = 0.0,
  });

  final int itemId;
  final double pcs;
  final double kg;
  final double bothPcs;
  final double bothKg;

  bool get hasStock => pcs > 0 || kg > 0 || bothPcs > 0 || bothKg > 0;

  @override
  List<Object?> get props => [itemId, pcs, kg, bothPcs, bothKg];
}

class OutwardOrder extends Equatable {
  const OutwardOrder({
    required this.id,
    required this.outwardNo,
    required this.entryDate,
    required this.customerId,
    required this.customerName,
    this.note = '',
    required this.items,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String outwardNo;
  final String entryDate;
  final int customerId;
  final String customerName;
  final String note;
  final List<OutwardLineItem> items;
  final String createdAt;
  final String updatedAt;

  @override
  List<Object?> get props => [
        id,
        outwardNo,
        entryDate,
        customerId,
        customerName,
        note,
        items,
        createdAt,
        updatedAt,
      ];
}

class OutwardLineInput extends Equatable {
  const OutwardLineInput({
    required this.itemId,
    this.description = '',
    required this.mode,
    this.qty = 0.0,
    this.pcsQty = 0.0,
    this.kgQty = 0.0,
    this.netWeight,
    this.grossWeight,
    this.ctnCount,
  });

  final int itemId;
  final String description;
  final StockMode mode;
  final double qty;
  final double pcsQty;
  final double kgQty;
  final double? netWeight;
  final double? grossWeight;
  final double? ctnCount;

  @override
  List<Object?> get props => [
        itemId,
        description,
        mode,
        qty,
        pcsQty,
        kgQty,
        netWeight,
        grossWeight,
        ctnCount,
      ];
}
