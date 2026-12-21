import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

final class AuthSplashStarted extends AuthEvent {
  const AuthSplashStarted();
}

final class AuthLoginSubmitted extends AuthEvent {
  const AuthLoginSubmitted({
    required this.email,
    required this.password,
    required this.hubName,
  });

  final String email;
  final String password;
  final String hubName;

  @override
  List<Object?> get props => [email, password, hubName];
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
