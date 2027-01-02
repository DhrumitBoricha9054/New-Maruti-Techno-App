import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

abstract interface class InwardRepository {
  Future<Result<List<InwardReceipt>>> getReceipts({
    String? search,
    InwardStatus? status,
    String? from,
    String? to,
    int? customerId,
  });

  Future<Result<String>> getNextNumber();

  Future<Result<InwardReceipt>> createReceipt({
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  });

  Future<Result<InwardReceipt>> updateReceipt({
    required int id,
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  });

  Future<Result<void>> deleteReceipt(int id);
}
