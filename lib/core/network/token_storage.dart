import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';

/// Abstraction for secure persistence of the JWT bearer token and cached session profile.
abstract interface class TokenStorage {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<String?> readCachedUserJson();

  Future<void> writeCachedUserJson(String userJson);

  Future<void> clearToken();
}

/// Secure storage implementation backed by `flutter_secure_storage`.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                resetOnError: true,
              ),
            );

  static const _tokenKey = 'nmt_jwt_token';
  static const _userKey = 'nmt_cached_user_json';
  final FlutterSecureStorage _storage;

  String? _memoryToken;
  String? _memoryUserJson;

  @override
  Future<String?> readToken() async {
    try {
      final value = await _storage.read(key: _tokenKey);
      if (value != null && value.isNotEmpty) {
        _memoryToken = value;
      }
      return value ?? _memoryToken;
    } catch (e) {
      if (_memoryToken != null) return _memoryToken;
      throw CacheException('Failed to read auth token: $e');
    }
  }

  @override
  Future<void> writeToken(String token) async {
    _memoryToken = token;
    try {
      await _storage.write(key: _tokenKey, value: token);
    } catch (e) {
      throw CacheException('Failed to save auth token: $e');
    }
  }

  @override
  Future<String?> readCachedUserJson() async {
    try {
      final value = await _storage.read(key: _userKey);
      if (value != null && value.isNotEmpty) {
        _memoryUserJson = value;
      }
      return value ?? _memoryUserJson;
    } catch (_) {
      return _memoryUserJson;
    }
  }

  @override
  Future<void> writeCachedUserJson(String userJson) async {
    _memoryUserJson = userJson;
    try {
      await _storage.write(key: _userKey, value: userJson);
    } catch (_) {
      // Non-fatal: token persistence still keeps the session alive.
    }
  }

  @override
  Future<void> clearToken() async {
    _memoryToken = null;
    _memoryUserJson = null;
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);
    } catch (e) {
      throw CacheException('Failed to clear auth token: $e');
    }
  }
}
