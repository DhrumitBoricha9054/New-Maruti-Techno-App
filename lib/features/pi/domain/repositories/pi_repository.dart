import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';

abstract interface class PiRepository {
  Future<Result<List<PurchaseOrder>>> getPurchases({
    String? search,
    String? from,
    String? to,
    int? supplierId,
  });

  Future<Result<PurchaseOrder>> getPurchaseDetail(int id);

  Future<Result<PurchaseOrder>> createPurchase({
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  });

  Future<Result<PurchaseOrder>> updatePurchase({
    required int id,
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  });

  Future<Result<void>> deletePurchase(int id);
}
