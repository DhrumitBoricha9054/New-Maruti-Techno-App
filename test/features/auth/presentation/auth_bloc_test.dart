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
    id: 'op-001',
    fullName: 'Elena Vance',
    firstName: 'Elena',
    initials: 'EV',
    email: 'elena.vance@oaklandhub.io',
    hubName: 'Oakland Hub',
    role: 'Shift Lead',
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const LoginParams(email: '', password: '', hubName: ''),
    );
    registerFallbackValue(WarehouseSound.loginSuccess);
  });

  setUp(() {
    checkSession = MockCheckSession();
    loginUser = MockLoginUser();
    logoutUser = MockLogoutUser();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<AuthBloc, AuthState>(
    'emits checking then unauthenticated when no session exists',
    build: () {
      when(() => checkSession(any())).thenAnswer((_) async => const Success(null));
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
      when(() => loginUser(any())).thenAnswer((_) async => const Success(session));
      return AuthBloc(
        checkSession: checkSession,
        loginUser: loginUser,
        logoutUser: logoutUser,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(
        email: 'elena.vance@oaklandhub.io',
        password: 'hub2026',
        hubName: 'Oakland Hub',
      ),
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
        (_) async => const FailureResult(AuthFailure('Invalid hub credentials.')),
      );
      return AuthBloc(
        checkSession: checkSession,
        loginUser: loginUser,
        logoutUser: logoutUser,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(
        email: 'elena.vance@oaklandhub.io',
        password: 'wrong',
        hubName: 'Oakland Hub',
      ),
    ),
    expect: () => const [
      AuthState(status: AuthStatus.submitting),
      AuthState(
        status: AuthStatus.failure,
        errorMessage: 'Invalid hub credentials.',
        errorTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.error)).called(1);
    },
  );
}
