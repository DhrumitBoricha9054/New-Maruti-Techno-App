import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/login_user.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late LoginUser useCase;

  const session = UserSession(
    id: '3',
    username: 'KADMIN',
    fullName: 'KADMIN',
    firstName: 'KADMIN',
    initials: 'KA',
    role: 'admin',
    pageAccess: [
      'dashboard',
      'inward',
      'outward',
      'item',
      'customer',
      'report',
      'users',
    ],
  );

  setUp(() {
    repository = MockAuthRepository();
    useCase = LoginUser(repository);
  });

  test('returns ValidationFailure when username is too short', () async {
    final result = await useCase(
      const LoginParams(username: 'ab', password: 'password123'),
    );

    expect(result, isA<FailureResult<UserSession>>());
    result.fold(
      onFailure: (failure) => expect(failure, isA<ValidationFailure>()),
      onSuccess: (_) => fail('Expected failure'),
    );
    verifyZeroInteractions(repository);
  });

  test('returns ValidationFailure when password is too short', () async {
    final result = await useCase(
      const LoginParams(username: 'KADMIN', password: '123'),
    );

    expect(result, isA<FailureResult<UserSession>>());
    verifyZeroInteractions(repository);
  });

  test('delegates to repository when inputs are valid', () async {
    when(
      () => repository.login(
        username: 'KADMIN',
        password: 'password123',
        hubName: 'New Maruti Techno',
      ),
    ).thenAnswer((_) async => const Success(session));

    final result = await useCase(
      const LoginParams(username: 'KADMIN', password: 'password123'),
    );

    expect(result, const Success(session));
  });
}
