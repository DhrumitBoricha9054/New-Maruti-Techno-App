import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';

class OutwardAllocation extends Equatable {
  const OutwardAllocation({
    required this.inwardNo,
    required this.inwardDate,
    required this.qty,
  });

  final String inwardNo;
  final String inwardDate;
  final double qty;

  @override
  List<Object?> get props => [inwardNo, inwardDate, qty];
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
    this.allocations = const [],
  });

  final int? id;
  final int itemId;
  final String itemName;
  final double itemWeight;
  final String description;
  final StockMode mode;
  final double qty;
  final List<OutwardAllocation> allocations;

  @override
  List<Object?> get props => [
        id,
        itemId,
        itemName,
        itemWeight,
        description,
        mode,
        qty,
        allocations,
      ];
}

class AvailableCustomerStock extends Equatable {
  const AvailableCustomerStock({
    required this.itemId,
    required this.pcs,
    required this.kg,
  });

  final int itemId;
  final int pcs;
  final double kg;

  bool get hasStock => pcs > 0 || kg > 0;

  @override
  List<Object?> get props => [itemId, pcs, kg];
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
    required this.qty,
  });

  final int itemId;
  final String description;
  final StockMode mode;
  final double qty;

  @override
  List<Object?> get props => [itemId, description, mode, qty];
}
