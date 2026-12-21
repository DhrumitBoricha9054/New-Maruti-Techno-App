import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/check_session.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/login_user.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/logout_user.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._checkSession,
    required this._loginUser,
    required this._logoutUser,
    required this._soundService,
  }) : super(const AuthState()) {
    on<AuthSplashStarted>(_onSplashStarted);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final CheckSession _checkSession;
  final LoginUser _loginUser;
  final LogoutUser _logoutUser;
  final SoundEffectService _soundService;

  Future<void> _onSplashStarted(
    AuthSplashStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.checking, clearError: true));
    final result = await _checkSession(const NoParams());
    result.fold(
      onFailure: (_) => emit(
        state.copyWith(status: AuthStatus.unauthenticated, clearSession: true),
      ),
      onSuccess: (session) {
        if (session == null) {
          emit(
            state.copyWith(status: AuthStatus.unauthenticated, clearSession: true),
          );
        } else {
          emit(
            state.copyWith(status: AuthStatus.authenticated, session: session),
          );
        }
      },
    );
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.submitting, clearError: true));
    final result = await _loginUser(
      LoginParams(
        email: event.email,
        password: event.password,
        hubName: event.hubName,
      ),
    );
    await result.fold(
      onFailure: (failure) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            status: AuthStatus.failure,
            errorMessage: failure.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (session) async {
        await _soundService.play(WarehouseSound.loginSuccess);
        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            session: session,
            clearError: true,
          ),
        );
      },
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _logoutUser(const NoParams());
    emit(
      state.copyWith(
        status: AuthStatus.unauthenticated,
        clearSession: true,
        clearError: true,
      ),
    );
  }
}
