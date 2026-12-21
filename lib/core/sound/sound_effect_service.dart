import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Semantic sound effects triggered by warehouse interactions.
enum WarehouseSound {
  dispatchOrder,
  qcVerified,
  statusUpdated,
  loginSuccess,
  error,
}

/// Plays crisp audio cues and subtle haptics for warehouse state transitions.
abstract interface class SoundEffectService {
  bool get isMuted;
  void setMuted(bool muted);
  Future<void> play(WarehouseSound sound);
}

class AudioplayersSoundEffectService implements SoundEffectService {
  AudioplayersSoundEffectService() : _player = AudioPlayer();

  final AudioPlayer _player;
  bool _isMuted = false;

  @override
  bool get isMuted => _isMuted;

  @override
  void setMuted(bool muted) {
    _isMuted = muted;
  }

  @override
  Future<void> play(WarehouseSound sound) async {
    try {
      await _triggerHaptic(sound);
      if (_isMuted) return;

      final assetPath = switch (sound) {
        WarehouseSound.dispatchOrder => 'sounds/dispatch_whoosh.wav',
        WarehouseSound.qcVerified => 'sounds/qc_verified.wav',
        WarehouseSound.statusUpdated => 'sounds/status_pop.wav',
        WarehouseSound.loginSuccess => 'sounds/login_success.wav',
        WarehouseSound.error => 'sounds/error_buzz.wav',
      };

      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setVolume(0.75);
      await _player.play(AssetSource(assetPath));
    } catch (e) {
      // Gracefully ignore audio backend failures in headless/test environments.
      debugPrint('SoundEffectService skipped audio playback: $e');
    }
  }

  Future<void> _triggerHaptic(WarehouseSound sound) async {
    switch (sound) {
      case WarehouseSound.dispatchOrder:
      case WarehouseSound.qcVerified:
      case WarehouseSound.loginSuccess:
        await HapticFeedback.mediumImpact();
      case WarehouseSound.statusUpdated:
        await HapticFeedback.lightImpact();
      case WarehouseSound.error:
        await HapticFeedback.heavyImpact();
    }
  }
}
