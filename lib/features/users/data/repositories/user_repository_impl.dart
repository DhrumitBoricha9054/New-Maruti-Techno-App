import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/users/data/datasources/user_remote_data_source.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';
import 'package:flutter_application_1/features/users/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  const UserRepositoryImpl(this._remoteDataSource);

  final UserRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<AppUser>>> getUsers({String? search, String? role}) async {
    try {
      final models = await _remoteDataSource.getUsers(search: search, role: role);
      return Success(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<AppUser>> createUser({
    required String username,
    required String fullName,
    required String password,
    required String role,
    String platform = 'both',
    bool isActive = true,
    List<String>? pageAccess,
  }) async {
    try {
      final model = await _remoteDataSource.createUser(
        username: username,
        fullName: fullName,
        password: password,
        role: role,
        platform: platform,
        isActive: isActive,
        pageAccess: pageAccess,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<AppUser>> updateUser({
    required int id,
    required String fullName,
    required String role,
    String? platform,
    required bool isActive,
    required List<String> pageAccess,
  }) async {
    try {
      final model = await _remoteDataSource.updateUser(
        id: id,
        fullName: fullName,
        role: role,
        platform: platform,
        isActive: isActive,
        pageAccess: pageAccess,
      );
      return Success(model.toEntity());
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<bool>> updateUserStatus({
    required int id,
    required bool isActive,
  }) async {
    try {
      final active = await _remoteDataSource.updateUserStatus(
        id: id,
        isActive: isActive,
      );
      return Success(active);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> resetPassword({
    required int id,
    required String password,
  }) async {
    try {
      await _remoteDataSource.resetPassword(id: id, password: password);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> deleteUser(int id) async {
    try {
      await _remoteDataSource.deleteUser(id);
      return const Success(null);
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
