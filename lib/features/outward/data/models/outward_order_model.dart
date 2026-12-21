import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

class OutwardOrderModel {
  const OutwardOrderModel({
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
  final String status;
  final String updatedAt;

  factory OutwardOrderModel.fromJson(Map<String, dynamic> json) {
    return OutwardOrderModel(
      id: json['id'] as String,
      clientName: json['clientName'] as String,
      carrier: json['carrier'] as String,
      destination: json['destination'] as String,
      units: json['units'] as int,
      status: json['status'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientName': clientName,
      'carrier': carrier,
      'destination': destination,
      'units': units,
      'status': status,
      'updatedAt': updatedAt,
    };
  }

  OutwardOrder toEntity() {
    return OutwardOrder(
      id: id,
      clientName: clientName,
      carrier: carrier,
      destination: destination,
      units: units,
      status: switch (status) {
        'packing' => OutwardStatus.packing,
        'inTransit' => OutwardStatus.inTransit,
        _ => OutwardStatus.delivered,
      },
      updatedAt: DateTime.parse(updatedAt),
    );
  }
}
