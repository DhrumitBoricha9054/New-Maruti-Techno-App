import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

abstract interface class InwardRepository {
  Future<Result<List<InwardReceipt>>> getReceipts();

  Future<Result<InwardReceipt>> verifyQc(String receiptId);

  Future<Result<InwardReceipt>> createReceipt({
    required String supplierName,
    required String itemName,
    required int quantity,
    required String dock,
  });
}
