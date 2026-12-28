import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/token_storage.dart';
import 'package:flutter_application_1/features/auth/data/datasources/auth_remote_data_source.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockTokenStorage extends Mock implements TokenStorage {}

void main() {
  late MockApiClient apiClient;
  late MockTokenStorage tokenStorage;
  late AuthRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = MockApiClient();
    tokenStorage = MockTokenStorage();
    dataSource = AuthRemoteDataSourceImpl(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );

    when(() => tokenStorage.writeToken(any())).thenAnswer((_) async {});
    when(() => tokenStorage.writeCachedUserJson(any()))
        .thenAnswer((_) async {});
    when(() => tokenStorage.clearToken()).thenAnswer((_) async {});
  });

  test('signIn calls /api/auth/mobile/login and persists token, platform and user JSON',
      () async {
    when(
      () => apiClient.post(
        '/api/auth/mobile/login',
        data: {'username': 'KADMIN', 'password': 'secret'},
      ),
    ).thenAnswer(
      (_) async => {
        'token': 'jwt-abc-123',
        'user': {
          'id': 3,
          'username': 'KADMIN',
          'fullName': 'KADMIN',
          'role': 'admin',
          'platform': 'mobile',
          'pageAccess': ['dashboard', 'inward'],
        },
      },
    );

    final session = await dataSource.signIn(
      username: 'KADMIN',
      password: 'secret',
    );

    expect(session.username, 'KADMIN');
    expect(session.platform, 'mobile');
    verify(() => tokenStorage.writeToken('jwt-abc-123')).called(1);
    verify(() => tokenStorage.writeCachedUserJson(any())).called(1);
  });

  test('signIn rethrows 403 ForbiddenException for web-only account', () async {
    when(
      () => apiClient.post(
        '/api/auth/mobile/login',
        data: {'username': 'WEBUSER', 'password': 'secret'},
      ),
    ).thenThrow(
      const ForbiddenException('This account is only allowed on Web.'),
    );

    await expectLater(
      () => dataSource.signIn(username: 'WEBUSER', password: 'secret'),
      throwsA(
        isA<ForbiddenException>().having(
          (e) => e.message,
          'message',
          'This account is only allowed on Web.',
        ),
      ),
    );
    verifyNever(() => tokenStorage.writeToken(any()));
  });

  test('getCurrentSession keeps user logged in from cache on network failure',
      () async {
    when(() => tokenStorage.readToken()).thenAnswer((_) async => 'jwt-abc-123');
    when(() => tokenStorage.readCachedUserJson()).thenAnswer(
      (_) async => jsonEncode({
        'id': 3,
        'username': 'KADMIN',
        'fullName': 'KADMIN',
        'role': 'admin',
        'pageAccess': ['dashboard', 'inward', 'outward'],
      }),
    );
    when(() => apiClient.get('/api/auth/me'))
        .thenThrow(const NetworkException());

    final session = await dataSource.getCurrentSession();

    expect(session, isNotNull);
    expect(session!.username, 'KADMIN');
    expect(session.pageAccess, ['dashboard', 'inward', 'outward']);
    verifyNever(() => tokenStorage.clearToken());
  });

  test('getCurrentSession refreshes cached user on /api/auth/me success',
      () async {
    when(() => tokenStorage.readToken()).thenAnswer((_) async => 'jwt-abc-123');
    when(() => tokenStorage.readCachedUserJson()).thenAnswer((_) async => null);
    when(() => apiClient.get('/api/auth/me')).thenAnswer(
      (_) async => {
        'user': {
          'id': 3,
          'username': 'KADMIN',
          'fullName': 'KADMIN',
          'role': 'admin',
          'isActive': true,
          'pageAccess': ['dashboard', 'item'],
        },
      },
    );

    final session = await dataSource.getCurrentSession();

    expect(session, isNotNull);
    expect(session!.pageAccess, ['dashboard', 'item']);
    verify(() => tokenStorage.writeCachedUserJson(any())).called(1);
  });

  test('getCurrentSession clears token and returns null when platform is web',
      () async {
    when(() => tokenStorage.readToken()).thenAnswer((_) async => 'jwt-abc-123');
    when(() => tokenStorage.readCachedUserJson()).thenAnswer((_) async => null);
    when(() => apiClient.get('/api/auth/me')).thenAnswer(
      (_) async => {
        'user': {
          'id': 7,
          'username': 'WEBONLY',
          'fullName': 'Web User',
          'role': 'user',
          'isActive': true,
          'platform': 'web',
          'pageAccess': ['dashboard'],
        },
      },
    );

    final session = await dataSource.getCurrentSession();

    expect(session, isNull);
    verify(() => tokenStorage.clearToken()).called(1);
  });

  test('getCurrentSession clears token and returns null on 401 AuthException',
      () async {
    when(() => tokenStorage.readToken()).thenAnswer((_) async => 'expired-jwt');
    when(() => tokenStorage.readCachedUserJson()).thenAnswer((_) async => null);
    when(() => apiClient.get('/api/auth/me'))
        .thenThrow(const AuthException('Session expired'));

    final session = await dataSource.getCurrentSession();

    expect(session, isNull);
    verify(() => tokenStorage.clearToken()).called(1);
  });
}
