import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

abstract interface class OutwardRepository {
  Future<Result<List<OutwardOrder>>> getOrders({
    String? search,
    String? from,
    String? to,
    int? customerId,
  });

  Future<Result<String>> getNextNumber();

  Future<Result<List<int>>> getOpenCustomerIds();

  Future<Result<List<AvailableCustomerStock>>> getAvailableStock({
    required int customerId,
    int? excludeOutwardId,
  });

  Future<Result<OutwardOrder>> createOrder({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  });

  Future<Result<OutwardOrder>> updateOrder({
    required int id,
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  });

  Future<Result<void>> deleteOrder(int id);
}
