import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';

class GetOutwardOrders implements UseCase<List<OutwardOrder>, String?> {
  const GetOutwardOrders(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<List<OutwardOrder>>> call([String? search]) {
    return _repository.getOrders(search: search);
  }

  Future<Result<List<OutwardOrder>>> fetchFiltered({
    String? search,
    String? from,
    String? to,
    int? customerId,
  }) {
    return _repository.getOrders(
      search: search,
      from: from,
      to: to,
      customerId: customerId,
    );
  }
}

class GetNextOutwardNumber implements UseCase<String, NoParams> {
  const GetNextOutwardNumber(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<String>> call(NoParams params) {
    return _repository.getNextNumber();
  }
}

class GetOpenOutwardCustomerIds implements UseCase<List<int>, NoParams> {
  const GetOpenOutwardCustomerIds(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<List<int>>> call(NoParams params) {
    return _repository.getOpenCustomerIds();
  }
}

class GetAvailableStockParams extends Equatable {
  const GetAvailableStockParams({
    required this.customerId,
    this.excludeOutwardId,
  });

  final int customerId;
  final int? excludeOutwardId;

  @override
  List<Object?> get props => [customerId, excludeOutwardId];
}

class GetAvailableOutwardStock
    implements UseCase<List<AvailableCustomerStock>, GetAvailableStockParams> {
  const GetAvailableOutwardStock(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<List<AvailableCustomerStock>>> call(
    GetAvailableStockParams params,
  ) {
    return _repository.getAvailableStock(
      customerId: params.customerId,
      excludeOutwardId: params.excludeOutwardId,
    );
  }
}

class OutwardEntryParams extends Equatable {
  const OutwardEntryParams({
    this.id,
    this.outwardNo,
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final int? id;
  final String? outwardNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<OutwardLineInput> items;

  @override
  List<Object?> get props => [id, outwardNo, entryDate, customerId, note, items];
}

ValidationFailure? _validateOutwardParams(OutwardEntryParams params) {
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
      return const ValidationFailure('Each line must select an available item.');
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

class CreateOutwardOrder implements UseCase<OutwardOrder, OutwardEntryParams> {
  const CreateOutwardOrder(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<OutwardOrder>> call(OutwardEntryParams params) {
    final err = _validateOutwardParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.createOrder(
      outwardNo: params.outwardNo?.trim().isEmpty == true
          ? null
          : params.outwardNo?.trim(),
      entryDate: params.entryDate.trim(),
      customerId: params.customerId,
      note: params.note.trim(),
      items: params.items,
    );
  }
}

class UpdateOutwardOrder implements UseCase<OutwardOrder, OutwardEntryParams> {
  const UpdateOutwardOrder(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<OutwardOrder>> call(OutwardEntryParams params) {
    if (params.id == null) {
      return Future.value(
        const FailureResult(ValidationFailure('Outward entry ID is required.')),
      );
    }
    final err = _validateOutwardParams(params);
    if (err != null) return Future.value(FailureResult(err));

    return _repository.updateOrder(
      id: params.id!,
      outwardNo: params.outwardNo?.trim().isEmpty == true
          ? null
          : params.outwardNo?.trim(),
      entryDate: params.entryDate.trim(),
      customerId: params.customerId,
      note: params.note.trim(),
      items: params.items,
    );
  }
}

class DeleteOutwardOrder implements UseCase<void, int> {
  const DeleteOutwardOrder(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deleteOrder(id);
  }
}
