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
    this.remainingQty = 0.0,
    this.usedQty = 0.0,
  });

  final int? id;
  final int itemId;
  final String itemName;
  final double itemWeight;
  final String description;
  final StockMode mode;
  final double qty;
  final double remainingQty;
  final double usedQty;

  @override
  List<Object?> get props => [
        id,
        itemId,
        itemName,
        itemWeight,
        description,
        mode,
        qty,
        remainingQty,
        usedQty,
      ];
}

class InwardReceipt extends Equatable {
  const InwardReceipt({
    required this.id,
    required this.inwardNo,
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
  final String entryDate;
  final int customerId;
  final String customerName;
  final String note;
  final InwardStatus status;
  final List<InwardLineItem> items;
  final String createdAt;
  final String updatedAt;

  bool get hasDispatchedStock => items.any((item) => item.usedQty > 0);

  @override
  List<Object?> get props => [
        id,
        inwardNo,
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
    required this.qty,
  });

  final int? id;
  final int itemId;
  final String description;
  final StockMode mode;
  final double qty;

  @override
  List<Object?> get props => [id, itemId, description, mode, qty];
}
