/// Base data-layer exception for remote server responses.
class ServerException implements Exception {
  const ServerException([
    this.message = 'Server error occurred.',
    this.statusCode,
  ]);

  final String message;
  final int? statusCode;
}

/// Data-layer exception for local cache or secure storage failures.
class CacheException implements Exception {
  const CacheException([this.message = 'Local storage error occurred.']);

  final String message;
}

/// Data-layer exception for authentication/401 failures.
class AuthException implements Exception {
  const AuthException([this.message = 'Authentication failed.']);

  final String message;
}

/// Data-layer exception for 403 RBAC permission denials.
class ForbiddenException implements Exception {
  const ForbiddenException([
    this.message = 'You do not have permission to perform this action.',
  ]);

  final String message;
}

/// Data-layer exception for 409 conflicts (insufficient stock, protected inward, duplicate).
class ConflictException implements Exception {
  const ConflictException([this.message = 'Conflict error occurred.']);

  final String message;
}

/// Data-layer exception for 400 validation errors from the API.
class ValidationException implements Exception {
  const ValidationException([this.message = 'Invalid input provided.']);

  final String message;
}

/// Data-layer exception for 423 PIN lockout (5 wrong attempts / 15 minutes).
class PinLockedException implements Exception {
  const PinLockedException([
    this.message =
        'PIN locked for 15 minutes due to 5 wrong attempts. Please sign in with password.',
  ]);

  final String message;
}

/// Data-layer exception for offline / timeout / socket connectivity failures.
class NetworkException implements Exception {
  const NetworkException([
    this.message = 'No internet connection. Check your Wi-Fi or mobile data.',
  ]);

  final String message;
}
