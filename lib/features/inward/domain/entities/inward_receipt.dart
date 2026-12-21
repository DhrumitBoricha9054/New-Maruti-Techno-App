import 'package:equatable/equatable.dart';

enum InwardStatus { pendingQc, received }

class InwardReceipt extends Equatable {
  const InwardReceipt({
    required this.id,
    required this.supplierName,
    required this.itemName,
    required this.quantity,
    required this.status,
    required this.dock,
    required this.timestamp,
  });

  final String id;
  final String supplierName;
  final String itemName;
  final int quantity;
  final InwardStatus status;
  final String dock;
  final DateTime timestamp;

  InwardReceipt copyWith({
    String? id,
    String? supplierName,
    String? itemName,
    int? quantity,
    InwardStatus? status,
    String? dock,
    DateTime? timestamp,
  }) {
    return InwardReceipt(
      id: id ?? this.id,
      supplierName: supplierName ?? this.supplierName,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      status: status ?? this.status,
      dock: dock ?? this.dock,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  List<Object?> get props => [id, supplierName, itemName, quantity, status, dock, timestamp];
}
