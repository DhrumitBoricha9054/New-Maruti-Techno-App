import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';

/// Base domain failure returned across repository and use-case boundaries.
abstract class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Failure triggered when cached or local storage operations fail.
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Unable to load local warehouse data.']);
}

/// Failure triggered when remote server operations fail.
class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'We could not load your data. Please try again.',
  ]);
}

/// Failure triggered when connectivity / timeouts prevent reaching the API.
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No internet connection. Check your Wi-Fi or mobile data.',
  ]);
}

/// Failure triggered when domain business rules or inputs are invalid (400).
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Failure triggered when authentication credentials or session checks fail (401).
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// Failure triggered when the user lacks page/action access (403).
class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message);
}

/// Failure triggered on 409 conflicts (e.g. insufficient stock, protected inward lines).
class ConflictFailure extends Failure {
  const ConflictFailure(super.message);
}

/// Maps typed data-layer exceptions into domain-safe [Failure] instances.
Failure mapExceptionToFailure(Object error) {
  return switch (error) {
    AuthException(:final message) => AuthFailure(message),
    ForbiddenException(:final message) => ForbiddenFailure(message),
    ConflictException(:final message) => ConflictFailure(message),
    ValidationException(:final message) => ValidationFailure(message),
    NetworkException(:final message) => NetworkFailure(message),
    CacheException(:final message) => CacheFailure(message),
    ServerException(:final message) => ServerFailure(message),
    _ => ServerFailure(error.toString()),
  };
}
