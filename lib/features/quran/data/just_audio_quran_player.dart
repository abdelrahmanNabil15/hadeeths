import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';

QuranAudioEngineState _engineStateOf(PlayerState state) {
  switch (state.processingState) {
    case ProcessingState.idle:
      return QuranAudioEngineState.idle;
    case ProcessingState.loading:
    case ProcessingState.buffering:
      return QuranAudioEngineState.loading;
    case ProcessingState.completed:
      return QuranAudioEngineState.completed;
    case ProcessingState.ready:
      return state.playing
          ? QuranAudioEngineState.playing
          : QuranAudioEngineState.paused;
  }
}

/// [QuranAudioPlayer] over `just_audio` (MIT), the same package already used for adhan preview
/// playback (`JustAudioAdhanPlayer`). Separate class: that one plays a local file once; this one
/// streams remote urls one after another. A second player loads the recording that comes next
/// ([prepare]) while the first plays; the two then change places, so there is no silence between
/// two verses for as long as a connection takes.
class JustAudioQuranPlayer implements QuranAudioPlayer {
  JustAudioQuranPlayer() {
    _listen();
  }

  /// The one heard, and the one that loads what comes next.
  AudioPlayer _player = AudioPlayer();
  AudioPlayer _standby = AudioPlayer();

  final _states = StreamController<QuranAudioEngineState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _durations = StreamController<Duration?>.broadcast();
  final _subscriptions = <StreamSubscription<void>>[];

  /// What [_standby] holds or is loading, and whether it got it.
  Uri? _prepared;
  Future<bool>? _ready;

  /// Counts what was asked to play: an earlier request that is still loading gives way.
  int _request = 0;

  void _listen() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions
      ..clear()
      ..add(_player.playerStateStream.map(_engineStateOf).listen(_states.add))
      ..add(_player.positionStream.listen(_positions.add))
      ..add(_player.durationStream.listen(_durations.add));
  }

  @override
  Future<void> prepare(Uri url) async {
    if (_prepared == url) return;
    _prepared = url;
    _ready = _load(_standby, url);
    await _ready;
  }

  /// A recording that cannot be had now is asked for again when its turn comes.
  Future<bool> _load(AudioPlayer player, Uri url) async {
    try {
      await player.stop();
      await player.setUrl(url.toString());
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> play(Uri url) async {
    final request = ++_request;
    final ready = _prepared == url && (await _ready ?? false);
    if (request != _request) return;
    if (ready) {
      final heard = _player;
      _player = _standby;
      _standby = heard;
      _prepared = null;
      _listen();
      unawaited(heard.stop());
    } else {
      await _player.setUrl(url.toString());
      if (request != _request) return;
    }
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.play();

  @override
  Future<void> stop() async {
    _request++;
    _prepared = null;
    await Future.wait([_player.stop(), _standby.stop()]);
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) =>
      Future.wait([_player.setSpeed(speed), _standby.setSpeed(speed)]);

  @override
  Stream<QuranAudioEngineState> get stateStream => _states.stream;

  @override
  Stream<Duration> get positionStream => _positions.stream;

  @override
  Stream<Duration?> get durationStream => _durations.stream;

  @override
  Future<void> dispose() async {
    _request++;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await Future.wait([_player.dispose(), _standby.dispose()]);
    await _states.close();
    await _positions.close();
    await _durations.close();
  }
}
