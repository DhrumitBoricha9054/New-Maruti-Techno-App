import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/network/api_config.dart';
import 'package:flutter_application_1/core/network/token_storage.dart';

/// Centralized Dio HTTP client with JWT Bearer injection and 401 session handling.
class ApiClient {
  ApiClient({
    required this._tokenStorage,
    Dio? dio,
    this.onUnauthorized,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 15),
                contentType: Headers.jsonContentType,
                responseType: ResponseType.json,
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublic = options.path == '/api/health' ||
              options.path == '/api/auth/login' ||
              options.path == '/api/auth/mobile/login';
          if (!isPublic) {
            try {
              final token = await _tokenStorage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            } catch (_) {
              // Ignore storage read errors here; unauthenticated request will 401 cleanly.
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          if (status == 401 &&
              path != '/api/auth/login' &&
              path != '/api/auth/mobile/login' &&
              path != '/api/auth/mobile/pin/verify' &&
              path != '/api/auth/mobile/pin') {
            try {
              await _tokenStorage.clearToken();
            } catch (_) {}
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenStorage _tokenStorage;
  final Dio _dio;

  /// Callback invoked when any authenticated API call returns 401 Unauthorized.
  void Function()? onUnauthorized;

  String get baseUrl => _dio.options.baseUrl;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _execute(
      () => _dio.get<dynamic>(path, queryParameters: queryParameters),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
  }) async {
    return _execute(() => _dio.post<dynamic>(path, data: data));
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
  }) async {
    return _execute(() => _dio.put<dynamic>(path, data: data));
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
  }) async {
    return _execute(() => _dio.patch<dynamic>(path, data: data));
  }

  Future<Map<String, dynamic>> delete(String path, {Object? data}) async {
    return _execute(() => _dio.delete<dynamic>(path, data: data));
  }

  Future<Uint8List> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'application/pdf'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const ServerException('Empty PDF response received.', 500);
      }
      return Uint8List.fromList(data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Map<String, dynamic>> _execute(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is Map<String, dynamic>) {
        return body;
      }
      if (body is Map) {
        return Map<String, dynamic>.from(body);
      }
      return const <String, dynamic>{};
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Exception _mapDioError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const NetworkException();
    }

    final response = error.response;
    if (response == null) {
      return const NetworkException();
    }

    final statusCode = response.statusCode ?? 500;
    final message = _extractMessage(response.data, statusCode);

    return switch (statusCode) {
      400 => ValidationException(message),
      401 => AuthException(message),
      403 => ForbiddenException(message),
      409 => ConflictException(message),
      423 => PinLockedException(message),
      429 => ServerException(
          message.isEmpty ? 'Too many requests. Please try again shortly.' : message,
          429,
        ),
      _ => ServerException(message, statusCode),
    };
  }

  String _extractMessage(dynamic data, int statusCode) {
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {}
    }
    if (data is String && data.trim().startsWith('{')) {
      try {
        data = jsonDecode(data);
      } catch (_) {}
    }
    if (data is Map) {
      final base = data['error']?.toString().trim();
      final details = data['details'];
      if (details is Map && details.isNotEmpty) {
        final firstVal = details.values.first;
        if (firstVal is List && firstVal.isNotEmpty) {
          final detailMsg = firstVal.first.toString().trim();
          if (detailMsg.isNotEmpty) {
            return base != null && base.isNotEmpty
                ? '$base: $detailMsg'
                : detailMsg;
          }
        }
      }
      if (base != null && base.isNotEmpty) {
        final attemptsLeft = data['attemptsLeft'];
        if (statusCode == 401 &&
            attemptsLeft != null &&
            !base.toLowerCase().contains('attempt')) {
          final n = int.tryParse(attemptsLeft.toString());
          if (n != null) {
            return '$base ($n attempt${n == 1 ? '' : 's'} left)';
          }
        }
        return base;
      }
    }

    return switch (statusCode) {
      400 => 'Invalid request parameters.',
      401 => 'Invalid credentials or session expired.',
      403 => 'You do not have permission for this action.',
      404 => 'Record not found.',
      409 => 'Action conflicts with existing stock or records.',
      429 => 'Too many requests. Please wait and try again.',
      _ => 'Server error ($statusCode). Please try again.',
    };
  }
}
