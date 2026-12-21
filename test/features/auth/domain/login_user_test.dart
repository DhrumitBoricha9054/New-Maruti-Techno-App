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
    id: 'op-001',
    fullName: 'Elena Vance',
    firstName: 'Elena',
    initials: 'EV',
    email: 'elena.vance@oaklandhub.io',
    hubName: 'Oakland Hub',
    role: 'Shift Lead',
  );

  setUp(() {
    repository = MockAuthRepository();
    useCase = LoginUser(repository);
  });

  test('returns ValidationFailure when email is invalid', () async {
    final result = await useCase(
      const LoginParams(
        email: 'invalid-email',
        password: 'hub2026',
        hubName: 'Oakland Hub',
      ),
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
      const LoginParams(
        email: 'elena.vance@oaklandhub.io',
        password: '123',
        hubName: 'Oakland Hub',
      ),
    );

    expect(result, isA<FailureResult<UserSession>>());
    verifyZeroInteractions(repository);
  });

  test('delegates to repository when inputs are valid', () async {
    when(
      () => repository.login(
        email: 'elena.vance@oaklandhub.io',
        password: 'hub2026',
        hubName: 'Oakland Hub',
      ),
    ).thenAnswer((_) async => const Success(session));

    final result = await useCase(
      const LoginParams(
        email: 'elena.vance@oaklandhub.io',
        password: 'hub2026',
        hubName: 'Oakland Hub',
      ),
    );

    expect(result, const Success(session));
  });
}
