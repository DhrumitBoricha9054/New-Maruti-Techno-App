import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

abstract interface class OutwardRepository {
  Future<Result<List<OutwardOrder>>> getOrders();

  Future<Result<OutwardOrder>> updateOrderStatus({
    required String orderId,
    required OutwardStatus status,
  });

  Future<Result<OutwardOrder>> createOrder({
    required String clientName,
    required String carrier,
    required String destination,
    required int units,
  });
}
