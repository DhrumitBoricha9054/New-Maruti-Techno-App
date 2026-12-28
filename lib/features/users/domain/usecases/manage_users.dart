import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';
import 'package:flutter_application_1/features/users/domain/repositories/user_repository.dart';

class GetUsersParams extends Equatable {
  const GetUsersParams({this.search, this.role});

  final String? search;
  final String? role;

  @override
  List<Object?> get props => [search, role];
}

class GetUsers implements UseCase<List<AppUser>, GetUsersParams> {
  const GetUsers(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<List<AppUser>>> call([GetUsersParams params = const GetUsersParams()]) {
    return _repository.getUsers(search: params.search, role: params.role);
  }
}

class CreateUserParams extends Equatable {
  const CreateUserParams({
    required this.username,
    required this.fullName,
    required this.password,
    required this.role,
    this.platform = 'both',
    this.isActive = true,
    this.pageAccess,
  });

  final String username;
  final String fullName;
  final String password;
  final String role;
  final String platform;
  final bool isActive;
  final List<String>? pageAccess;

  @override
  List<Object?> get props => [
        username,
        fullName,
        password,
        role,
        platform,
        isActive,
        pageAccess,
      ];
}

class CreateUser implements UseCase<AppUser, CreateUserParams> {
  const CreateUser(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<AppUser>> call(CreateUserParams params) {
    final username = params.username.trim().toLowerCase();
    final fullName = params.fullName.trim();
    if (username.length < 3 || username.length > 60) {
      return Future.value(
        const FailureResult(ValidationFailure('Username must be 3 to 60 characters.')),
      );
    }
    if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(username)) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Username can only use a-z, 0-9, ., _, and -.'),
        ),
      );
    }
    if (fullName.isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Full name is required.')),
      );
    }
    if (params.password.length < 6) {
      return Future.value(
        const FailureResult(ValidationFailure('Password must be at least 6 characters.')),
      );
    }
    return _repository.createUser(
      username: username,
      fullName: fullName,
      password: params.password,
      role: params.role,
      platform: params.platform,
      isActive: params.isActive,
      pageAccess: params.pageAccess,
    );
  }
}

class UpdateUserParams extends Equatable {
  const UpdateUserParams({
    required this.id,
    required this.fullName,
    required this.role,
    this.platform,
    required this.isActive,
    required this.pageAccess,
  });

  final int id;
  final String fullName;
  final String role;
  final String? platform;
  final bool isActive;
  final List<String> pageAccess;

  @override
  List<Object?> get props =>
      [id, fullName, role, platform, isActive, pageAccess];
}

class UpdateUser implements UseCase<AppUser, UpdateUserParams> {
  const UpdateUser(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<AppUser>> call(UpdateUserParams params) {
    if (params.fullName.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Full name is required.')),
      );
    }
    return _repository.updateUser(
      id: params.id,
      fullName: params.fullName.trim(),
      role: params.role,
      platform: params.platform,
      isActive: params.isActive,
      pageAccess: params.pageAccess,
    );
  }
}

class ToggleUserStatusParams extends Equatable {
  const ToggleUserStatusParams({required this.id, required this.isActive});

  final int id;
  final bool isActive;

  @override
  List<Object?> get props => [id, isActive];
}

class ToggleUserStatus implements UseCase<bool, ToggleUserStatusParams> {
  const ToggleUserStatus(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<bool>> call(ToggleUserStatusParams params) {
    return _repository.updateUserStatus(id: params.id, isActive: params.isActive);
  }
}

class ResetUserPasswordParams extends Equatable {
  const ResetUserPasswordParams({required this.id, required this.password});

  final int id;
  final String password;

  @override
  List<Object?> get props => [id, password];
}

class ResetUserPassword implements UseCase<void, ResetUserPasswordParams> {
  const ResetUserPassword(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<void>> call(ResetUserPasswordParams params) {
    if (params.password.length < 6) {
      return Future.value(
        const FailureResult(ValidationFailure('Password must be at least 6 characters.')),
      );
    }
    return _repository.resetPassword(id: params.id, password: params.password);
  }
}

class DeleteUser implements UseCase<void, int> {
  const DeleteUser(this._repository);

  final UserRepository _repository;

  @override
  Future<Result<void>> call(int id) {
    return _repository.deleteUser(id);
  }
}
