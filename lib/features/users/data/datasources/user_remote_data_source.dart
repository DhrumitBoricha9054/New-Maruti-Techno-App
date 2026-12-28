import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/users/data/models/app_user_model.dart';

abstract interface class UserRemoteDataSource {
  Future<List<AppUserModel>> getUsers({String? search, String? role});

  Future<AppUserModel> createUser({
    required String username,
    required String fullName,
    required String password,
    required String role,
    String platform = 'both',
    bool isActive = true,
    List<String>? pageAccess,
  });

  Future<AppUserModel> updateUser({
    required int id,
    required String fullName,
    required String role,
    String? platform,
    required bool isActive,
    required List<String> pageAccess,
  });

  Future<bool> updateUserStatus({required int id, required bool isActive});

  Future<void> resetPassword({required int id, required String password});

  Future<void> deleteUser(int id);
}

class UserRemoteDataSourceImpl implements UserRemoteDataSource {
  const UserRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<AppUserModel>> getUsers({String? search, String? role}) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (role != null && role.trim().isNotEmpty) {
      query['role'] = role.trim();
    }
    final json = await _apiClient.get(
      '/api/users',
      queryParameters: query.isEmpty ? null : query,
    );
    final raw = (json['users'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => AppUserModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<AppUserModel> createUser({
    required String username,
    required String fullName,
    required String password,
    required String role,
    String platform = 'both',
    bool isActive = true,
    List<String>? pageAccess,
  }) async {
    final json = await _apiClient.post(
      '/api/users',
      data: {
        'username': username,
        'fullName': fullName,
        'password': password,
        'role': role,
        'platform': platform,
        'isActive': isActive,
        'pageAccess': ?pageAccess,
      },
    );
    return AppUserModel.fromJson(
      Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
    );
  }

  @override
  Future<AppUserModel> updateUser({
    required int id,
    required String fullName,
    required String role,
    String? platform,
    required bool isActive,
    required List<String> pageAccess,
  }) async {
    final json = await _apiClient.put(
      '/api/users/$id',
      data: {
        'fullName': fullName,
        'role': role,
        'platform': ?platform,
        'isActive': isActive,
        'pageAccess': pageAccess,
      },
    );
    return AppUserModel.fromJson(
      Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
    );
  }

  @override
  Future<bool> updateUserStatus({
    required int id,
    required bool isActive,
  }) async {
    final json = await _apiClient.patch(
      '/api/users/$id/status',
      data: {'isActive': isActive},
    );
    return json['isActive'] is bool ? json['isActive'] as bool : isActive;
  }

  @override
  Future<void> resetPassword({
    required int id,
    required String password,
  }) async {
    await _apiClient.patch(
      '/api/users/$id/password',
      data: {'password': password},
    );
  }

  @override
  Future<void> deleteUser(int id) async {
    await _apiClient.delete('/api/users/$id');
  }
}
