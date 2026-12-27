import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';

abstract interface class CustomerRepository {
  Future<Result<List<Customer>>> getCustomers({
    String? search,
    PartyType? type,
  });

  Future<Result<Customer>> getCustomer(int id);

  Future<Result<Customer>> createCustomer({
    required String name,
    PartyType partyType = PartyType.customer,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  });

  Future<Result<Customer>> updateCustomer({
    required int id,
    required String name,
    PartyType partyType = PartyType.customer,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  });

  Future<Result<void>> deleteCustomer(int id);
}
