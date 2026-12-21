import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';

class LoginParams extends Equatable {
  const LoginParams({
    required this.email,
    required this.password,
    required this.hubName,
  });

  final String email;
  final String password;
  final String hubName;

  @override
  List<Object?> get props => [email, password, hubName];
}

class LoginUser implements UseCase<UserSession, LoginParams> {
  const LoginUser(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<UserSession>> call(LoginParams params) {
    final trimmedEmail = params.email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      return Future.value(
        const FailureResult(ValidationFailure('Please enter a valid work email.')),
      );
    }
    if (params.password.length < 4) {
      return Future.value(
        const FailureResult(ValidationFailure('Password must be at least 4 characters.')),
      );
    }
    return _repository.login(
      email: trimmedEmail,
      password: params.password,
      hubName: params.hubName,
    );
  }
}
