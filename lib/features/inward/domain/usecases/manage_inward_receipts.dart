import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class InwardEntryParams extends Equatable {
  const InwardEntryParams({
    this.id,
    this.inwardNo,
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final int? id;
  final String? inwardNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<InwardLineInput> items;

  @override
  List<Object?> get props => [id, inwardNo, entryDate, customerId, note, items];
}

ValidationFailure? _validateInwardParams(InwardEntryParams params) {
  if ((params.inwardNo ?? '').trim().isEmpty) {
    return const ValidationFailure('Inward No is required.');
  }
  if (params.customerId <= 0) {
    return const ValidationFailure('Please select a customer party.');
  }
  if (params.entryDate.trim().isEmpty) {
    return const ValidationFailure('Entry date is required.');
  }
  if (params.items.isEmpty) {
    return const ValidationFailure('Add at least one item line.');
  }
  for (final line in params.items) {
    if (line.itemId <= 0) {
      return const ValidationFailure('Each line must select an assigned item.');
    }
    if (line.mode == StockMode.both) {
      if (line.pcsQty <= 0 || line.kgQty <= 0) {
        return const ValidationFailure(
          'BOTH mode requires both PCS and KG greater than zero.',
        );
      }
    } else if (line.qty <= 0) {
      return const ValidationFailure('Quantity must be greater than zero.');
    }
  }
  return null;
}

class CreateInwardReceipt
    implements UseCase<InwardReceipt, InwardEntryParams> {
  const CreateInwardReceipt(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<InwardReceipt>> call(InwardEntryParams params) {
    final err = _validateInwardParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.createReceipt(
      inwardNo: params.inwardNo!.trim(),
      entryDate: params.entryDate.trim(),
      customerId: params.customerId,
      note: params.note.trim(),
      items: params.items,
    );
  }
}

class UpdateInwardReceipt
    implements UseCase<InwardReceipt, InwardEntryParams> {
  const UpdateInwardReceipt(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<InwardReceipt>> call(InwardEntryParams params) {
    if (params.id == null) {
      return Future.value(
        const FailureResult(ValidationFailure('Inward entry ID is required.')),
      );
    }
    final err = _validateInwardParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.updateReceipt(
      id: params.id!,
      inwardNo: params.inwardNo!.trim(),
      entryDate: params.entryDate.trim(),
      customerId: params.customerId,
      note: params.note.trim(),
      items: params.items,
    );
  }
}

class DeleteInwardReceipt implements UseCase<void, int> {
  const DeleteInwardReceipt(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deleteReceipt(id);
  }
}
