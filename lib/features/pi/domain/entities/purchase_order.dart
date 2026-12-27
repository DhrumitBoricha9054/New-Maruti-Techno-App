import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';

class PurchaseLineItem extends Equatable {
  const PurchaseLineItem({
    this.id,
    required this.itemId,
    this.itemName = '',
    this.unitFormat = 'PCS',
    required this.qty,
    required this.rate,
    this.lineTotal = 0.0,
  });

  final int? id;
  final int itemId;
  final String itemName;
  final String unitFormat;
  final double qty;
  final double rate;
  final double lineTotal;

  double get computedTotal => lineTotal > 0 ? lineTotal : qty * rate;

  String get formattedQty =>
      '${StockModeX.formatDecimal(qty)} $unitFormat';

  @override
  List<Object?> get props => [
        id,
        itemId,
        itemName,
        unitFormat,
        qty,
        rate,
        lineTotal,
      ];
}

class PurchaseOrder extends Equatable {
  const PurchaseOrder({
    required this.id,
    required this.challanNo,
    required this.entryDate,
    required this.supplierId,
    required this.supplierName,
    this.note = '',
    this.gstEnabled = false,
    this.gstPercent = 0.0,
    this.subtotal = 0.0,
    this.gstAmount = 0.0,
    this.grandTotal = 0.0,
    required this.items,
    this.createdAt = '',
    this.updatedAt = '',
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
  final List<PurchaseLineItem> items;
  final String createdAt;
  final String updatedAt;

  @override
  List<Object?> get props => [
        id,
        challanNo,
        entryDate,
        supplierId,
        supplierName,
        note,
        gstEnabled,
        gstPercent,
        subtotal,
        gstAmount,
        grandTotal,
        items,
        createdAt,
        updatedAt,
      ];
}

class PurchaseLineInput extends Equatable {
  const PurchaseLineInput({
    required this.itemId,
    required this.qty,
    required this.rate,
  });

  final int itemId;
  final double qty;
  final double rate;

  @override
  List<Object?> get props => [itemId, qty, rate];
}
