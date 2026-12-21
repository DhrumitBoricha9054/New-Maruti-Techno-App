import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';

abstract interface class OutwardLocalDataSource {
  Future<List<OutwardOrderModel>> getOrders();

  Future<OutwardOrderModel> updateOrderStatus({
    required String orderId,
    required String status,
  });

  Future<OutwardOrderModel> createOrder({
    required String clientName,
    required String carrier,
    required String destination,
    required int units,
  });
}

class OutwardLocalDataSourceImpl implements OutwardLocalDataSource {
  final List<OutwardOrderModel> _orders = [
    OutwardOrderModel(
      id: 'OUT-8834',
      clientName: 'Meridian Studio',
      carrier: 'FedEx Freight',
      destination: 'San Jose, CA',
      units: 185,
      status: 'packing',
      updatedAt: DateTime(2026, 12, 20, 14, 30).toIso8601String(),
    ),
    OutwardOrderModel(
      id: 'OUT-8833',
      clientName: 'Horizon Retail Group',
      carrier: 'UPS Ground',
      destination: 'Seattle, WA',
      units: 320,
      status: 'inTransit',
      updatedAt: DateTime(2026, 12, 20, 13, 10).toIso8601String(),
    ),
    OutwardOrderModel(
      id: 'OUT-8832',
      clientName: 'Apex Studio',
      carrier: 'Local Courier',
      destination: 'San Francisco, CA',
      units: 45,
      status: 'inTransit',
      updatedAt: DateTime(2026, 12, 20, 12, 40).toIso8601String(),
    ),
    OutwardOrderModel(
      id: 'OUT-8831',
      clientName: 'Veloce Architecture',
      carrier: 'Local Courier',
      destination: 'San Francisco, CA',
      units: 140,
      status: 'delivered',
      updatedAt: DateTime(2026, 12, 20, 10, 5).toIso8601String(),
    ),
    OutwardOrderModel(
      id: 'OUT-8830',
      clientName: 'Nordic Light Labs',
      carrier: 'DHL Express',
      destination: 'Portland, OR',
      units: 210,
      status: 'packing',
      updatedAt: DateTime(2026, 12, 20, 9, 15).toIso8601String(),
    ),
    OutwardOrderModel(
      id: 'OUT-8829',
      clientName: 'Forma Interior',
      carrier: 'FedEx Freight',
      destination: 'Sacramento, CA',
      units: 95,
      status: 'inTransit',
      updatedAt: DateTime(2026, 12, 19, 16, 40).toIso8601String(),
    ),
  ];

  int _sequence = 8835;

  @override
  Future<List<OutwardOrderModel>> getOrders() async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return List<OutwardOrderModel>.unmodifiable(_orders);
  }

  @override
  Future<OutwardOrderModel> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw CacheException('Order $orderId not found.');
    }
    final current = _orders[index];
    final updated = OutwardOrderModel(
      id: current.id,
      clientName: current.clientName,
      carrier: current.carrier,
      destination: current.destination,
      units: current.units,
      status: status,
      updatedAt: DateTime.now().toIso8601String(),
    );
    _orders[index] = updated;
    return updated;
  }

  @override
  Future<OutwardOrderModel> createOrder({
    required String clientName,
    required String carrier,
    required String destination,
    required int units,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final created = OutwardOrderModel(
      id: 'OUT-${_sequence++}',
      clientName: clientName,
      carrier: carrier.isEmpty ? 'FedEx Freight' : carrier,
      destination: destination,
      units: units,
      status: 'packing',
      updatedAt: DateTime.now().toIso8601String(),
    );
    _orders.insert(0, created);
    return created;
  }
}
