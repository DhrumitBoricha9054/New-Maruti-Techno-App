import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';

abstract interface class UserRepository {
  Future<Result<List<AppUser>>> getUsers({String? search, String? role});

  Future<Result<AppUser>> createUser({
    required String username,
    required String fullName,
    required String password,
    required String role,
    String platform = 'both',
    bool isActive = true,
    List<String>? pageAccess,
  });

  Future<Result<AppUser>> updateUser({
    required int id,
    required String fullName,
    required String role,
    String? platform,
    required bool isActive,
    required List<String> pageAccess,
  });

  Future<Result<bool>> updateUserStatus({
    required int id,
    required bool isActive,
  });

  Future<Result<void>> resetPassword({
    required int id,
    required String password,
  });

  Future<Result<void>> deleteUser(int id);
}
