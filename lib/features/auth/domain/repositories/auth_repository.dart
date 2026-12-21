import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

/// Contract for warehouse operator authentication and session management.
abstract interface class AuthRepository {
  Future<Result<UserSession?>> checkSession();

  Future<Result<UserSession>> login({
    required String email,
    required String password,
    required String hubName,
  });

  Future<Result<void>> logout();
}
