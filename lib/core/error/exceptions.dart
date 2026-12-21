/// Data-layer exception for simulated or remote server failures.
class ServerException implements Exception {
  const ServerException([this.message = 'Server error occurred.']);

  final String message;
}

/// Data-layer exception for local cache or in-memory store failures.
class CacheException implements Exception {
  const CacheException([this.message = 'Local storage error occurred.']);

  final String message;
}

/// Data-layer exception for authentication failures.
class AuthException implements Exception {
  const AuthException([this.message = 'Authentication failed.']);

  final String message;
}
