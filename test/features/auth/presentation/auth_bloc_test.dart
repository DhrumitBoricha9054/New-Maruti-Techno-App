import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/check_session.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/login_user.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/logout_user.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';

class MockCheckSession extends Mock implements CheckSession {}

class MockLoginUser extends Mock implements LoginUser {}

class MockLogoutUser extends Mock implements LogoutUser {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockCheckSession checkSession;
  late MockLoginUser loginUser;
  late MockLogoutUser logoutUser;
  late MockSoundEffectService soundService;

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

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const LoginParams(username: '', password: ''));
    registerFallbackValue(WarehouseSound.loginSuccess);
  });

  setUp(() {
    checkSession = MockCheckSession();
    loginUser = MockLoginUser();
    logoutUser = MockLogoutUser();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
    when(() => logoutUser(any())).thenAnswer((_) async => const Success(null));
  });

  blocTest<AuthBloc, AuthState>(
    'emits checking then unauthenticated when no session exists',
    build: () {
      when(() => checkSession(any()))
          .thenAnswer((_) async => const Success(null));
      return AuthBloc(
        checkSession: checkSession,
        loginUser: loginUser,
        logoutUser: logoutUser,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const AuthSplashStarted()),
    expect: () => const [
      AuthState(status: AuthStatus.checking),
      AuthState(status: AuthStatus.unauthenticated),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits submitting then authenticated and plays login sound on success',
    build: () {
      when(() => loginUser(any()))
          .thenAnswer((_) async => const Success(session));
      return AuthBloc(
        checkSession: checkSession,
        loginUser: loginUser,
        logoutUser: logoutUser,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(username: 'KADMIN', password: 'password123'),
    ),
    expect: () => const [
      AuthState(status: AuthStatus.submitting),
      AuthState(status: AuthStatus.authenticated, session: session),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.loginSuccess)).called(1);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'emits failure and plays error sound on invalid login',
    build: () {
      when(() => loginUser(any())).thenAnswer(
        (_) async => const FailureResult(AuthFailure('Invalid credentials.')),
      );
      return AuthBloc(
        checkSession: checkSession,
        loginUser: loginUser,
        logoutUser: logoutUser,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(username: 'KADMIN', password: 'wrong'),
    ),
    expect: () => const [
      AuthState(status: AuthStatus.submitting),
      AuthState(
        status: AuthStatus.failure,
        errorMessage: 'Invalid credentials.',
        errorTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.error)).called(1);
    },
  );
}
