import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class VerifyInwardQc implements UseCase<InwardReceipt, String> {
  const VerifyInwardQc(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<InwardReceipt>> call(String receiptId) {
    if (receiptId.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Receipt ID is required.')),
      );
    }
    return _repository.verifyQc(receiptId);
  }
}

class CreateInwardReceiptParams extends Equatable {
  const CreateInwardReceiptParams({
    required this.supplierName,
    required this.itemName,
    required this.quantity,
    required this.dock,
  });

  final String supplierName;
  final String itemName;
  final int quantity;
  final String dock;

  @override
  List<Object?> get props => [supplierName, itemName, quantity, dock];
}

class CreateInwardReceipt implements UseCase<InwardReceipt, CreateInwardReceiptParams> {
  const CreateInwardReceipt(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<InwardReceipt>> call(CreateInwardReceiptParams params) {
    if (params.supplierName.trim().isEmpty || params.itemName.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Supplier and item name are required.')),
      );
    }
    if (params.quantity <= 0) {
      return Future.value(
        const FailureResult(ValidationFailure('Quantity must be greater than zero.')),
      );
    }
    return _repository.createReceipt(
      supplierName: params.supplierName.trim(),
      itemName: params.itemName.trim(),
      quantity: params.quantity,
      dock: params.dock.trim(),
    );
  }
}
