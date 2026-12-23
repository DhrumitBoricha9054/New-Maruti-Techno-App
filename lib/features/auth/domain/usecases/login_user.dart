import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';

class LoginParams extends Equatable {
  const LoginParams({
    required this.username,
    required this.password,
    this.hubName = 'New Maruti Techno',
  });

  final String username;
  final String password;
  final String hubName;

  @override
  List<Object?> get props => [username, password, hubName];
}

class LoginUser implements UseCase<UserSession, LoginParams> {
  const LoginUser(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<UserSession>> call(LoginParams params) {
    final trimmedUsername = params.username.trim();
    if (trimmedUsername.length < 3) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Username must be at least 3 characters.'),
        ),
      );
    }
    if (params.password.length < 4) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Password must be at least 4 characters.'),
        ),
      );
    }
    return _repository.login(
      username: trimmedUsername,
      password: params.password,
      hubName: params.hubName,
    );
  }
}
