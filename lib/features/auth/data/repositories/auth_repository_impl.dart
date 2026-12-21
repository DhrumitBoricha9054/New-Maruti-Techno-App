import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._localDataSource);

  final AuthLocalDataSource _localDataSource;

  @override
  Future<Result<UserSession?>> checkSession() async {
    try {
      final session = await _localDataSource.getCachedSession();
      return Success(session?.toEntity());
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<UserSession>> login({
    required String email,
    required String password,
    required String hubName,
  }) async {
    try {
      final session = await _localDataSource.signIn(
        email: email,
        password: password,
        hubName: hubName,
      );
      return Success(session.toEntity());
    } on AuthException catch (e) {
      return FailureResult(AuthFailure(e.message));
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await _localDataSource.clearSession();
      return const Success(null);
    } on CacheException catch (e) {
      return FailureResult(CacheFailure(e.message));
    }
  }
}
