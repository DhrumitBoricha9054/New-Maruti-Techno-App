import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/repositories/customer_repository.dart';

class GetCustomers implements UseCase<List<Customer>, String?> {
  const GetCustomers(this._repository);

  final CustomerRepository _repository;

  @override
  Future<Result<List<Customer>>> call([String? search]) {
    return _repository.getCustomers(search: search);
  }
}

class CustomerParams extends Equatable {
  const CustomerParams({
    this.id,
    required this.name,
    this.partyType = PartyType.customer,
    this.phone = '',
    this.email = '',
    this.itemIds = const [],
  });

  final int? id;
  final String name;
  final PartyType partyType;
  final String phone;
  final String email;
  final List<int> itemIds;

  @override
  List<Object?> get props => [id, name, partyType, phone, email, itemIds];
}

class CreateCustomer implements UseCase<Customer, CustomerParams> {
  const CreateCustomer(this._repository);

  final CustomerRepository _repository;

  @override
  Future<Result<Customer>> call(CustomerParams params) {
    final trimmedName = params.name.trim();
    if (trimmedName.isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Party name is required.')),
      );
    }
    return _repository.createCustomer(
      name: trimmedName,
      partyType: params.partyType,
      phone: params.phone.trim(),
      email: params.email.trim(),
      itemIds: params.itemIds,
    );
  }
}

class UpdateCustomer implements UseCase<Customer, CustomerParams> {
  const UpdateCustomer(this._repository);

  final CustomerRepository _repository;

  @override
  Future<Result<Customer>> call(CustomerParams params) {
    final id = params.id;
    final trimmedName = params.name.trim();
    if (id == null || trimmedName.isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Party ID and name are required.')),
      );
    }
    return _repository.updateCustomer(
      id: id,
      name: trimmedName,
      partyType: params.partyType,
      phone: params.phone.trim(),
      email: params.email.trim(),
      itemIds: params.itemIds,
    );
  }
}

class DeleteCustomer implements UseCase<void, int> {
  const DeleteCustomer(this._repository);

  final CustomerRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deleteCustomer(id);
  }
}
