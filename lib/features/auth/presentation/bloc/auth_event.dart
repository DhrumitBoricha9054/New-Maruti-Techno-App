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
    required this.username,
    required this.password,
    this.hubName = 'New Maruti Techno',
  });

  final String username;
  final String password;
  final String hubName;

  @override
  List<Object?> get props => [username, password, hubName];
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}

final class AuthSessionRefreshed extends AuthEvent {
  const AuthSessionRefreshed();
}
