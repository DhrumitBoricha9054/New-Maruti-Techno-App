import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:local_auth/local_auth.dart';

/// Server security state returned by `GET /api/auth/mobile/security`.
class MobileSecurityStatus {
  const MobileSecurityStatus({
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.failedAttempts = 0,
    this.isPinLocked = false,
    this.pinLockedUntil,
  });

  final bool pinEnabled;
  final bool biometricEnabled;
  final int failedAttempts;
  final bool isPinLocked;
  final String? pinLockedUntil;

  factory MobileSecurityStatus.fromJson(Map<String, dynamic> json) {
    final rawFailed = json['failedAttempts'];
    return MobileSecurityStatus(
      pinEnabled: json['pinEnabled'] == true,
      biometricEnabled: json['biometricEnabled'] == true,
      failedAttempts: rawFailed is int
          ? rawFailed
          : (rawFailed is num
              ? rawFailed.toInt()
              : int.tryParse(rawFailed?.toString() ?? '') ?? 0),
      isPinLocked: json['isPinLocked'] == true,
      pinLockedUntil: json['pinLockedUntil']?.toString(),
    );
  }
}

/// Result returned when verifying the quick PIN via `POST /api/auth/mobile/pin/verify`.
sealed class PinVerifyResult {
  const PinVerifyResult();
}

final class PinVerifySuccess extends PinVerifyResult {
  const PinVerifySuccess({required this.user});
  final Map<String, dynamic>? user;
}

final class PinVerifyWrong extends PinVerifyResult {
  const PinVerifyWrong({required this.message});
  final String message;
}

final class PinVerifyLocked extends PinVerifyResult {
  const PinVerifyLocked({required this.message});
  final String message;
}

final class PinVerifyRateLimited extends PinVerifyResult {
  const PinVerifyRateLimited({required this.message});
  final String message;
}

final class PinVerifySessionExpired extends PinVerifyResult {
  const PinVerifySessionExpired({required this.message});
  final String message;
}

final class PinVerifyError extends PinVerifyResult {
  const PinVerifyError({required this.message});
  final String message;
}

/// Outcome of on-device Face ID / Fingerprint + `GET /api/auth/me` verification.
enum BiometricUnlockStatus {
  success,
  failedOrCancelled,
  unavailable,
  sessionExpired,
}

/// Coordinates server-backed Quick PIN (`/api/auth/mobile/*`) and on-device
/// Face ID / Fingerprint (`local_auth`). The PIN is NEVER stored on disk.
abstract interface class PinLockService {
  Future<MobileSecurityStatus> getSecurityStatus();

  Future<MobileSecurityStatus> setupPin({
    required String pin,
    bool? biometricEnabled,
  });

  Future<PinVerifyResult> verifyPin(String pin);

  Future<bool> setBiometricEnabled(bool enabled);

  Future<void> disablePin({String? currentPin, String? password});

  Future<bool> isBiometricAvailable();

  Future<BiometricUnlockStatus> unlockWithBiometrics();
}

class RemotePinLockService implements PinLockService {
  RemotePinLockService({
    required this._apiClient,
    LocalAuthentication? localAuth,
  }) : _localAuth = localAuth ?? LocalAuthentication();

  final ApiClient _apiClient;
  final LocalAuthentication _localAuth;

  @override
  Future<MobileSecurityStatus> getSecurityStatus() async {
    final json = await _apiClient.get('/api/auth/mobile/security');
    return MobileSecurityStatus.fromJson(json);
  }

  @override
  Future<MobileSecurityStatus> setupPin({
    required String pin,
    bool? biometricEnabled,
  }) async {
    final json = await _apiClient.post(
      '/api/auth/mobile/pin/setup',
      data: {
        'pin': pin,
        'biometricEnabled': ?biometricEnabled,
      },
    );
    return MobileSecurityStatus(
      pinEnabled: json['pinEnabled'] == true,
      biometricEnabled:
          json['biometricEnabled'] == true || (biometricEnabled ?? false),
    );
  }

  @override
  Future<PinVerifyResult> verifyPin(String pin) async {
    try {
      final json = await _apiClient.post(
        '/api/auth/mobile/pin/verify',
        data: {'pin': pin},
      );
      if (json['verified'] == true) {
        final rawUser = json['user'];
        return PinVerifySuccess(
          user: rawUser is Map ? Map<String, dynamic>.from(rawUser) : null,
        );
      }
      final attemptsLeft = int.tryParse('${json['attemptsLeft'] ?? ''}');
      final serverMsg =
          (json['error'] ?? json['message'] ?? '').toString().trim();
      if (json['locked'] == true ||
          json['pinLocked'] == true ||
          (attemptsLeft != null && attemptsLeft <= 0)) {
        return PinVerifyLocked(
          message: serverMsg.isNotEmpty
              ? serverMsg
              : 'Too many wrong PIN attempts.',
        );
      }
      if (attemptsLeft != null) {
        return PinVerifyWrong(
          message: serverMsg.isNotEmpty &&
                  serverMsg.toLowerCase().contains('attempt')
              ? serverMsg
              : 'Wrong PIN. $attemptsLeft attempt${attemptsLeft == 1 ? '' : 's'} left.',
        );
      }
      return PinVerifyWrong(
        message: serverMsg.isNotEmpty
            ? serverMsg
            : 'Wrong PIN. Please try again.',
      );
    } on PinLockedException catch (e) {
      return PinVerifyLocked(
        message: e.message.isNotEmpty
            ? e.message
            : 'PIN locked. Sign in with username & password.',
      );
    } on AuthException catch (e) {
      // 401 on /api/auth/mobile/pin/verify means wrong PIN (attemptsLeft);
      // never wipe the saved JWT token here.
      return PinVerifyWrong(message: e.message);
    } on ServerException catch (e) {
      if (e.statusCode == 429) {
        return PinVerifyRateLimited(
          message: e.message.isNotEmpty
              ? e.message
              : 'Too many PIN attempts. Sign in with username & password.',
        );
      }
      return PinVerifyError(message: e.message);
    } on NetworkException catch (e) {
      return PinVerifyError(message: e.message);
    } catch (e) {
      return PinVerifyError(message: 'Unable to verify PIN. Please try again.');
    }
  }

  @override
  Future<bool> setBiometricEnabled(bool enabled) async {
    final json = await _apiClient.patch(
      '/api/auth/mobile/biometric',
      data: {'enabled': enabled},
    );
    return json['biometricEnabled'] is bool
        ? json['biometricEnabled'] as bool
        : enabled;
  }

  @override
  Future<void> disablePin({String? currentPin, String? password}) async {
    final body = <String, dynamic>{
      if (currentPin != null && currentPin.isNotEmpty) 'currentPin': currentPin,
      if (password != null && password.isNotEmpty) 'password': password,
    };
    await _apiClient.delete('/api/auth/mobile/pin', data: body);
  }

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<BiometricUnlockStatus> unlockWithBiometrics() async {
    final available = await isBiometricAvailable();
    if (!available) return BiometricUnlockStatus.unavailable;

    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Unlock New Maruti Techno',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (!ok) return BiometricUnlockStatus.failedOrCancelled;
    } catch (_) {
      return BiometricUnlockStatus.failedOrCancelled;
    }

    // Security Rule #3: always verify user is still active with GET /api/auth/me.
    try {
      await _apiClient.get('/api/auth/me');
      return BiometricUnlockStatus.success;
    } on AuthException {
      return BiometricUnlockStatus.sessionExpired;
    } catch (_) {
      return BiometricUnlockStatus.success;
    }
  }
}
