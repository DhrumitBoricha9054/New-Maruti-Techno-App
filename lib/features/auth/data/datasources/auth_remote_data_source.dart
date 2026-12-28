import 'dart:convert';

import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/token_storage.dart';
import 'package:flutter_application_1/features/auth/data/models/user_session_model.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

abstract interface class AuthRemoteDataSource {
  Future<UserSessionModel?> getCurrentSession();

  Future<UserSessionModel> signIn({
    required String username,
    required String password,
    String hubName,
  });

  Future<void> clearSession();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl({
    required this._apiClient,
    required this._tokenStorage,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<UserSessionModel?> getCurrentSession() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.trim().isEmpty) {
      return null;
    }

    final cachedUser = _decodeCachedUser(
      await _tokenStorage.readCachedUserJson(),
    );

    try {
      final json = await _apiClient.get('/api/auth/me');
      final rawUser = json['user'];
      final Map<String, dynamic>? userMap = rawUser is Map
          ? Map<String, dynamic>.from(rawUser)
          : (json.containsKey('username') ? json : null);

      if (userMap == null) {
        return cachedUser;
      }

      if (userMap['isActive'] == false ||
          UserPlatform.normalize(userMap['platform']?.toString()) ==
              UserPlatform.web) {
        await _tokenStorage.clearToken();
        return null;
      }

      await _tokenStorage.writeCachedUserJson(jsonEncode(userMap));
      return UserSessionModel.fromJson(userMap);
    } on AuthException {
      // Server explicitly rejected the token (expired or user deactivated).
      await _tokenStorage.clearToken();
      return null;
    } catch (_) {
      // Keep the user logged in using their cached session or JWT claims if offline
      // or experiencing transient server errors on startup.
      if (cachedUser != null) {
        return cachedUser;
      }
      final jwtUser = _decodeJwtFallback(token);
      if (jwtUser != null) {
        return jwtUser;
      }
      rethrow;
    }
  }

  @override
  Future<UserSessionModel> signIn({
    required String username,
    required String password,
    String hubName = 'New Maruti Techno',
  }) async {
    final json = await _apiClient.post(
      '/api/auth/mobile/login',
      data: {
        'username': username,
        'password': password,
      },
    );

    final token = (json['token'] ?? '').toString();
    final rawUser = json['user'];
    if (token.isEmpty || rawUser is! Map) {
      throw const ServerException('Malformed login response from server.');
    }

    final userMap = Map<String, dynamic>.from(rawUser);
    await _tokenStorage.writeToken(token);
    await _tokenStorage.writeCachedUserJson(jsonEncode(userMap));
    return UserSessionModel.fromJson(userMap, hubName: hubName);
  }

  @override
  Future<void> clearSession() async {
    try {
      final token = await _tokenStorage.readToken();
      if (token != null && token.trim().isNotEmpty) {
        await _apiClient.post('/api/auth/logout');
      }
    } catch (_) {
      // Best-effort audit log; always clear local credentials cleanly.
    }
    await _tokenStorage.clearToken();
  }

  UserSessionModel? _decodeCachedUser(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map) {
        return UserSessionModel.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  UserSessionModel? _decodeJwtFallback(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is! Map) return null;

      final map = Map<String, dynamic>.from(payload);
      final exp = map['exp'];
      if (exp is num &&
          DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000)
              .isBefore(DateTime.now())) {
        return null;
      }

      if (map['username'] == null && map['id'] == null && map['sub'] == null) {
        return null;
      }

      return UserSessionModel.fromJson({
        'id': map['id'] ?? map['userId'] ?? map['sub'] ?? '0',
        'username': map['username'] ?? map['sub'] ?? 'user',
        'fullName': map['fullName'] ?? map['username'] ?? 'User',
        'role': map['role'] ?? 'operator',
        'platform': map['platform'] ?? UserPlatform.both,
        'pageAccess': map['pageAccess'] ?? const <String>[],
      });
    } catch (_) {
      return null;
    }
  }
}
