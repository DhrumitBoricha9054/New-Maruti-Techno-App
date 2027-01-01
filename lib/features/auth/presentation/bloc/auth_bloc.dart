import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/error/failures.dart';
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
    on<AuthSessionExpired>(_onSessionExpired);
    on<AuthSessionRefreshed>(_onSessionRefreshed);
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
      onFailure: (failure) {
        // If offline while validating token, move to login with connection hint or retry.
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            clearSession: true,
            errorMessage: failure is NetworkFailure ? failure.message : null,
          ),
        );
      },
      onSuccess: (session) {
        if (session == null) {
          emit(
            state.copyWith(status: AuthStatus.unauthenticated, clearSession: true),
          );
        } else {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              session: session,
              clearError: true,
            ),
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
        username: event.username,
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

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.unauthenticated) return;
    await _logoutUser(const NoParams());
    emit(
      state.copyWith(
        status: AuthStatus.failure,
        clearSession: true,
        errorMessage: 'Session expired or deactivated. Please sign in again.',
        errorTick: state.errorTick + 1,
      ),
    );
  }

  Future<void> _onSessionRefreshed(
    AuthSessionRefreshed event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status != AuthStatus.authenticated) return;
    final result = await _checkSession(const NoParams());
    result.fold(
      onFailure: (_) {},
      onSuccess: (session) {
        if (session != null && session != state.session) {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              session: session,
              clearError: true,
            ),
          );
        }
      },
    );
  }
}
