import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/customers/data/models/customer_model.dart';

abstract interface class CustomerRemoteDataSource {
  Future<List<CustomerModel>> getCustomers({String? search});

  Future<CustomerModel> getCustomer(int id);

  Future<CustomerModel> createCustomer({
    required String name,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  });

  Future<CustomerModel> updateCustomer({
    required int id,
    required String name,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  });

  Future<void> deleteCustomer(int id);
}

class CustomerRemoteDataSourceImpl implements CustomerRemoteDataSource {
  const CustomerRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<CustomerModel>> getCustomers({String? search}) async {
    final trimmed = search?.trim() ?? '';
    final json = await _apiClient.get(
      '/api/customers',
      queryParameters: trimmed.isEmpty ? null : {'search': trimmed},
    );
    final raw = (json['customers'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<CustomerModel> getCustomer(int id) async {
    final json = await _apiClient.get('/api/customers/$id');
    return CustomerModel.fromJson(
      Map<String, dynamic>.from((json['customer'] as Map?) ?? const {}),
    );
  }

  @override
  Future<CustomerModel> createCustomer({
    required String name,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  }) async {
    final json = await _apiClient.post(
      '/api/customers',
      data: {
        'name': name,
        if (phone.isNotEmpty) 'phone': phone,
        if (email.isNotEmpty) 'email': email,
        'itemIds': itemIds,
      },
    );
    return CustomerModel.fromJson(
      Map<String, dynamic>.from((json['customer'] as Map?) ?? const {}),
    );
  }

  @override
  Future<CustomerModel> updateCustomer({
    required int id,
    required String name,
    String phone = '',
    String email = '',
    List<int> itemIds = const [],
  }) async {
    final json = await _apiClient.put(
      '/api/customers/$id',
      data: {
        'name': name,
        'phone': phone,
        'email': email,
        'itemIds': itemIds,
      },
    );
    return CustomerModel.fromJson(
      Map<String, dynamic>.from((json['customer'] as Map?) ?? const {}),
    );
  }

  @override
  Future<void> deleteCustomer(int id) async {
    await _apiClient.delete('/api/customers/$id');
  }
}
