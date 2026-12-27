import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';
import 'package:flutter_application_1/features/pi/domain/repositories/pi_repository.dart';

class GetPurchaseOrders implements UseCase<List<PurchaseOrder>, String?> {
  const GetPurchaseOrders(this._repository);

  final PiRepository _repository;

  @override
  Future<Result<List<PurchaseOrder>>> call([String? search]) {
    return _repository.getPurchases(search: search);
  }

  Future<Result<List<PurchaseOrder>>> fetchFiltered({
    String? search,
    String? from,
    String? to,
    int? supplierId,
  }) {
    return _repository.getPurchases(
      search: search,
      from: from,
      to: to,
      supplierId: supplierId,
    );
  }
}

class GetPurchaseOrderDetail implements UseCase<PurchaseOrder, int> {
  const GetPurchaseOrderDetail(this._repository);

  final PiRepository _repository;

  @override
  Future<Result<PurchaseOrder>> call(int id) {
    return _repository.getPurchaseDetail(id);
  }
}

class PurchaseOrderParams extends Equatable {
  const PurchaseOrderParams({
    this.id,
    required this.challanNo,
    required this.entryDate,
    required this.supplierId,
    this.note = '',
    this.gstEnabled = false,
    this.gstPercent = 0.0,
    required this.items,
  });

  final int? id;
  final String challanNo;
  final String entryDate;
  final int supplierId;
  final String note;
  final bool gstEnabled;
  final double gstPercent;
  final List<PurchaseLineInput> items;

  @override
  List<Object?> get props => [
        id,
        challanNo,
        entryDate,
        supplierId,
        note,
        gstEnabled,
        gstPercent,
        items,
      ];
}

ValidationFailure? _validatePurchaseParams(PurchaseOrderParams params) {
  if (params.challanNo.trim().isEmpty) {
    return const ValidationFailure('Challan No is required.');
  }
  if (params.supplierId <= 0) {
    return const ValidationFailure('Please select a supplier party.');
  }
  if (params.entryDate.trim().isEmpty) {
    return const ValidationFailure('Entry date is required.');
  }
  if (params.items.isEmpty) {
    return const ValidationFailure('Add at least one item row.');
  }
  for (final line in params.items) {
    if (line.itemId <= 0) {
      return const ValidationFailure('Each row must select a supplier item.');
    }
    if (line.qty <= 0) {
      return const ValidationFailure('Quantity must be greater than zero.');
    }
    if (line.rate < 0) {
      return const ValidationFailure('Rate cannot be negative.');
    }
  }
  return null;
}

class CreatePurchaseOrder
    implements UseCase<PurchaseOrder, PurchaseOrderParams> {
  const CreatePurchaseOrder(this._repository);

  final PiRepository _repository;

  @override
  Future<Result<PurchaseOrder>> call(PurchaseOrderParams params) {
    final err = _validatePurchaseParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.createPurchase(
      challanNo: params.challanNo.trim(),
      entryDate: params.entryDate.trim(),
      supplierId: params.supplierId,
      note: params.note.trim(),
      gstEnabled: params.gstEnabled,
      gstPercent: params.gstEnabled ? params.gstPercent : 0.0,
      items: params.items,
    );
  }
}

class UpdatePurchaseOrder
    implements UseCase<PurchaseOrder, PurchaseOrderParams> {
  const UpdatePurchaseOrder(this._repository);

  final PiRepository _repository;

  @override
  Future<Result<PurchaseOrder>> call(PurchaseOrderParams params) {
    if (params.id == null) {
      return Future.value(
        const FailureResult(ValidationFailure('Purchase ID is required.')),
      );
    }
    final err = _validatePurchaseParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.updatePurchase(
      id: params.id!,
      challanNo: params.challanNo.trim(),
      entryDate: params.entryDate.trim(),
      supplierId: params.supplierId,
      note: params.note.trim(),
      gstEnabled: params.gstEnabled,
      gstPercent: params.gstEnabled ? params.gstPercent : 0.0,
      items: params.items,
    );
  }
}

class DeletePurchaseOrder implements UseCase<void, int> {
  const DeletePurchaseOrder(this._repository);

  final PiRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deletePurchase(id);
  }
}
