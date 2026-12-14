import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:mynewapp/features/adhan_sounds/domain/adhan_player.dart';

/// [AdhanPlayer] over `just_audio` (MIT).
class JustAudioAdhanPlayer implements AdhanPlayer {
  JustAudioAdhanPlayer([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  Timer? _fade;

  /// How long the sound takes to rise from silence to the chosen volume. An adhan that starts at
  /// full volume wakes people with a jolt, so it comes in gently.
  static const fadeIn = Duration(milliseconds: 2500);
  static const _fadeStep = Duration(milliseconds: 100);

  @override
  Future<void> play(String path, {double volume = 1}) async {
    _fade?.cancel();
    final target = volume.clamp(0.0, 1.0);
    await _player.setVolume(0);
    await _player.setFilePath(path);
    await _player.play();
    final steps = fadeIn.inMilliseconds ~/ _fadeStep.inMilliseconds;
    var step = 0;
    _fade = Timer.periodic(_fadeStep, (timer) {
      step++;
      if (step >= steps) {
        timer.cancel();
        _player.setVolume(target);
      } else {
        _player.setVolume(target * step / steps);
      }
    });
  }

  @override
  Future<void> stop() {
    _fade?.cancel();
    return _player.stop();
  }

  @override
  Stream<void> get onComplete => _player.playerStateStream
      .where((state) => state.processingState == ProcessingState.completed)
      .map((_) {});

  @override
  Future<void> dispose() {
    _fade?.cancel();
    return _player.dispose();
  }
}
