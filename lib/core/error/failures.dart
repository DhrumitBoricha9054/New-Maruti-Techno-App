import 'package:equatable/equatable.dart';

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

/// Failure triggered when remote or simulated network operations fail.
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Could not load orders. Check your connection.']);
}

/// Failure triggered when domain business rules or inputs are invalid.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Failure triggered when authentication credentials or session checks fail.
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}
