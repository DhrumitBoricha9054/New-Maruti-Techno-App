import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

enum AuthStatus { initial, checking, unauthenticated, submitting, authenticated, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.session,
    this.errorMessage,
    this.errorTick = 0,
  });

  final AuthStatus status;
  final UserSession? session;
  final String? errorMessage;
  final int errorTick;

  AuthState copyWith({
    AuthStatus? status,
    UserSession? session,
    String? errorMessage,
    int? errorTick,
    bool clearError = false,
    bool clearSession = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorTick: errorTick ?? this.errorTick,
    );
  }

  @override
  List<Object?> get props => [status, session, errorMessage, errorTick];
}
