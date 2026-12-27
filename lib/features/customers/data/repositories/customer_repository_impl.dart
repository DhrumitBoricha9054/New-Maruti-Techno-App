import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/customers/data/datasources/customer_remote_data_source.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/repositories/customer_repository.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  const CustomerRepositoryImpl(this._remoteDataSource);

  final CustomerRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<Customer>>> getCustomers({
    String? search,
    PartyType? type,
  }) async {
    try {
      final models =
          await _remoteDataSource.getCustomers(search: search, type: type);
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<Customer>> getCustomer(int id) async {
    try {
      final model = await _remoteDataSource.getCustomer(id);
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<Customer>> createCustomer({
    required String name,
    PartyType partyType = PartyType.customer,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  }) async {
    try {
      final model = await _remoteDataSource.createCustomer(
        name: name,
        partyType: partyType,
        phone: phone,
        email: email,
        itemIds: itemIds,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<Customer>> updateCustomer({
    required int id,
    required String name,
    PartyType partyType = PartyType.customer,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  }) async {
    try {
      final model = await _remoteDataSource.updateCustomer(
        id: id,
        name: name,
        partyType: partyType,
        phone: phone,
        email: email,
        itemIds: itemIds,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteCustomer(int id) async {
    try {
      await _remoteDataSource.deleteCustomer(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
