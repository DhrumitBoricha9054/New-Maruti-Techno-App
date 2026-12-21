import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/features/auth/data/models/user_session_model.dart';

abstract interface class AuthLocalDataSource {
  Future<UserSessionModel?> getCachedSession();

  Future<UserSessionModel> signIn({
    required String email,
    required String password,
    required String hubName,
  });

  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  UserSessionModel? _activeSession;

  @override
  Future<UserSessionModel?> getCachedSession() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    return _activeSession;
  }

  @override
  Future<UserSessionModel> signIn({
    required String email,
    required String password,
    required String hubName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (password == 'wrong' || password.trim().isEmpty) {
      throw const AuthException('Invalid hub credentials. Please check your password.');
    }

    final localPart = email.split('@').first;
    final cleanFirst = localPart.contains('.')
        ? localPart.split('.').first
        : (localPart.isEmpty ? 'Elena' : localPart);
    final capitalizedFirst =
        '${cleanFirst[0].toUpperCase()}${cleanFirst.substring(1).toLowerCase()}';
    final isElena = email.toLowerCase().contains('elena');

    final session = UserSessionModel(
      id: 'op-001',
      fullName: isElena ? 'Elena Vance' : '$capitalizedFirst Operator',
      firstName: isElena ? 'Elena' : capitalizedFirst,
      initials: isElena ? 'EV' : capitalizedFirst.substring(0, 2).toUpperCase(),
      email: email,
      hubName: hubName,
      role: 'Shift Lead',
    );
    _activeSession = session;
    return session;
  }

  @override
  Future<void> clearSession() async {
    _activeSession = null;
  }
}
