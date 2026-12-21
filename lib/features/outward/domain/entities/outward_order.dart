import 'package:equatable/equatable.dart';

enum OutwardStatus { packing, inTransit, delivered }

class OutwardOrder extends Equatable {
  const OutwardOrder({
    required this.id,
    required this.clientName,
    required this.carrier,
    required this.destination,
    required this.units,
    required this.status,
    required this.updatedAt,
  });

  final String id;
  final String clientName;
  final String carrier;
  final String destination;
  final int units;
  final OutwardStatus status;
  final DateTime updatedAt;

  OutwardOrder copyWith({
    String? id,
    String? clientName,
    String? carrier,
    String? destination,
    int? units,
    OutwardStatus? status,
    DateTime? updatedAt,
  }) {
    return OutwardOrder(
      id: id ?? this.id,
      clientName: clientName ?? this.clientName,
      carrier: carrier ?? this.carrier,
      destination: destination ?? this.destination,
      units: units ?? this.units,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, clientName, carrier, destination, units, status, updatedAt];
}
