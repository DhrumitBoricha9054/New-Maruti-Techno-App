import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';

export 'package:flutter_application_1/core/utils/stock_mode.dart';

enum InwardStatus { pending, partial, completed }

class InwardLineItem extends Equatable {
  const InwardLineItem({
    this.id,
    required this.itemId,
    this.itemName = '',
    this.itemWeight = 0.0,
    this.description = '',
    required this.mode,
    required this.qty,
    this.pcsQty = 0.0,
    this.kgQty = 0.0,
    this.remainingQty = 0.0,
    this.remainingPcs = 0.0,
    this.remainingKg = 0.0,
    this.usedQty = 0.0,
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

  String get formattedTotal {
    if (mode == StockMode.both) {
      return '${StockModeX.formatDecimal(pcsQty)} PCS / ${kgQty.toStringAsFixed(3)} KG';
    }
    return '${mode.formatQty(qty)} ${mode.label}';
  }

  String get formattedRemaining {
    if (mode == StockMode.both) {
      return '${StockModeX.formatDecimal(remainingPcs)} PCS / ${remainingKg.toStringAsFixed(3)} KG';
    }
    return '${mode.formatQty(remainingQty)} ${mode.label}';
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
        remainingQty,
        remainingPcs,
        remainingKg,
        usedQty,
        netWeight,
        grossWeight,
        ctnCount,
      ];
}

class InwardReceipt extends Equatable {
  const InwardReceipt({
    required this.id,
    required this.inwardNo,
    this.referenceNo = '',
    required this.entryDate,
    required this.customerId,
    required this.customerName,
    this.note = '',
    required this.status,
    required this.items,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String inwardNo;
  final String referenceNo;
  final String entryDate;
  final int customerId;
  final String customerName;
  final String note;
  final InwardStatus status;
  final List<InwardLineItem> items;
  final String createdAt;
  final String updatedAt;

  String get displayRefNo =>
      referenceNo.trim().isNotEmpty ? referenceNo.trim() : inwardNo;

  bool get hasDispatchedStock => items.any((item) => item.usedQty > 0);

  @override
  List<Object?> get props => [
        id,
        inwardNo,
        referenceNo,
        entryDate,
        customerId,
        customerName,
        note,
        status,
        items,
        createdAt,
        updatedAt,
      ];
}

class InwardLineInput extends Equatable {
  const InwardLineInput({
    this.id,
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

  final int? id;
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
        id,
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
