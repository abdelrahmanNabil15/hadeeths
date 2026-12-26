import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

enum AudioPlaybackStatus { idle, loading, playing, paused, failure }

class QuranAudioState {
  const QuranAudioState({
    this.status = AudioPlaybackStatus.idle,
    this.failure,
    this.verse,
    this.position = Duration.zero,
    this.duration,
    this.speed = 1,
    this.repeat = 1,
    this.sleepMinutes,
    this.sleepAt,
  });

  final AudioPlaybackStatus status;

  /// Set only when [status] is [AudioPlaybackStatus.failure].
  final Failure? failure;

  /// The verse loading, playing or paused; `null` only in the initial [AudioPlaybackStatus.idle].
  final VerseRef? verse;
  final Duration position;

  /// `null` until the player reports it (shortly after loading starts).
  final Duration? duration;

  /// How fast it is read; 1 is the reciter's own pace.
  final double speed;

  /// How many times each verse is heard before the next; [endless] for as long as it plays.
  final int repeat;
  static const endless = 0;

  /// The sleep timer chosen, and when it ends; null while it is off.
  final int? sleepMinutes;
  final DateTime? sleepAt;

  QuranAudioState copyWith({
    Duration? position,
    Duration? duration,
    double? speed,
    int? repeat,
  }) => QuranAudioState(
    status: status,
    failure: failure,
    verse: verse,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    speed: speed ?? this.speed,
    repeat: repeat ?? this.repeat,
    sleepMinutes: sleepMinutes,
    sleepAt: sleepAt,
  );

  /// Another moment of playback under the same choices.
  QuranAudioState _now(
    AudioPlaybackStatus status, {
    VerseRef? verse,
    Failure? failure,
    Duration position = Duration.zero,
    Duration? duration,
  }) => QuranAudioState(
    status: status,
    failure: failure,
    verse: verse,
    position: position,
    duration: duration,
    speed: speed,
    repeat: repeat,
    sleepMinutes: sleepMinutes,
    sleepAt: sleepAt,
  );

  QuranAudioState _sleeping(int? minutes, DateTime? at) => QuranAudioState(
    status: status,
    failure: failure,
    verse: verse,
    position: position,
    duration: duration,
    speed: speed,
    repeat: repeat,
    sleepMinutes: minutes,
    sleepAt: at,
  );
}

/// Plays one reciter's recitation, verse by verse, for the reader's recitation bar: resolves each
/// verse's audio url through the proxy (`QuranContentRepository.recitationAudioUrl`), then hands
/// it to a [QuranAudioPlayer], auto-advancing to the next verse when one finishes. Built fresh per
/// `SuraReaderPage` (like `QuranContentCubit`), so playback stops when the reader closes --
/// foreground only for this version, see `docs/QURAN_API_REFACTOR_PLAN.md` flag D.
class QuranAudioCubit extends Cubit<QuranAudioState> {
  /// [library] has the recordings on the device, which are played from there; with [keepListened] a
  /// verse listened to is kept in it, and [onKept] told.
  QuranAudioCubit(
    this._repository,
    this._player, {
    this._library,
    this._keepListened,
    this._onKept,
  }) : super(const QuranAudioState()) {
    _engineSub = _player.stateStream.listen(_onEngineState);
    _positionSub = _player.positionStream.listen(
      (p) => emit(state.copyWith(position: p)),
    );
    _durationSub = _player.durationStream.listen(
      (d) => emit(state.copyWith(duration: d)),
    );
  }

  final QuranContentRepository _repository;
  final QuranAudioPlayer _player;
  final RecitationLibrary? _library;
  final bool Function()? _keepListened;
  final void Function()? _onKept;
  late final StreamSubscription<QuranAudioEngineState> _engineSub;
  late final StreamSubscription<Duration> _positionSub;
  late final StreamSubscription<Duration?> _durationSub;

  /// Whose recitation is playing, or was last asked for.
  int? get reciterId => _reciterId;
  int? _reciterId;
  int _firstVerse = 1;
  int _lastVerse = 1;

  /// Counts requests to play: an answer to an earlier one is dropped.
  int _request = 0;

  /// How many times the verse has been heard to its end.
  int _heard = 0;

  /// The addresses already asked for: the verse playing, to repeat it, and the one after it, so
  /// one follows the other without a wait.
  final _urls = <VerseRef, Future<Result<Uri>>>{};

  Timer? _sleep;

  /// The sleep timer has ended; playback stops with the verse, not in the middle of it.
  bool _drowsy = false;

  /// Plays [reciterId]'s recitation of [verse], replacing anything already playing. [firstVerse]/
  /// [lastVerse] bound [next]/[previous] and where auto-advance stops, i.e. the open sura's verse
  /// range.
  Future<void> play({
    required int reciterId,
    required VerseRef verse,
    required int firstVerse,
    required int lastVerse,
  }) {
    if (_reciterId != reciterId) _urls.clear();
    _reciterId = reciterId;
    _firstVerse = firstVerse;
    _lastVerse = lastVerse;
    _heard = 0;
    return _start(verse);
  }

  Future<Result<Uri>> _url(VerseRef verse) => _urls[verse] ??= _find(verse);

  Future<Result<Uri>> _find(VerseRef verse) async {
    final kept = _library?.find(_reciterId!, verse);
    if (kept != null) return Success(kept);
    final reciterId = _reciterId!;
    final found = await _repository.recitationAudioUrl(
      reciterId: reciterId,
      verse: verse,
    );
    return switch (found) {
      Success(:final value) when AudioPiece.of(value) != null => Result.guard(
        () => _piece(reciterId, verse, value),
      ),
      _ => found,
    };
  }

  /// A verse out of a recording of its whole sura: only its part is fetched, then played from the
  /// device.
  Future<Uri> _piece(int reciterId, VerseRef verse, Uri source) async {
    final library = _library;
    if (library == null) throw const Failure(FailureKind.notFound);
    if (_keepListened?.call() ?? false) {
      try {
        final file = await library.keep(reciterId, verse, source);
        _onKept?.call();
        return file;
      } on RecitationStorageException {
        // Heard without being kept.
      }
    }
    return library.borrow(reciterId, verse, source);
  }

  /// Keeps [verse], when the user chose to; returns where to play it from.
  Future<Uri> _keep(VerseRef verse, Uri url) async {
    final library = _library;
    if (library == null ||
        url.isScheme('file') ||
        !(_keepListened?.call() ?? false)) {
      return url;
    }
    try {
      final file = await library.keep(_reciterId!, verse, url);
      _onKept?.call();
      return file;
    } on Object {
      // Heard from the source instead.
      return url;
    }
  }

  Future<void> _start(VerseRef verse, {bool replaced = false}) async {
    final request = ++_request;
    bool stale() => isClosed || request != _request;
    emit(state._now(AudioPlaybackStatus.loading, verse: verse));
    _urls.removeWhere((v, _) => v != verse);
    final result = await _url(verse);
    if (stale()) return;
    switch (result) {
      case Success(:final value):
        try {
          await _player.play(value);
        } on Object {
          if (stale()) return;
          _urls.clear();
          if (value.isScheme('file') && !replaced) {
            // The file is damaged: the source has it whole.
            await _library?.removeVerse(_reciterId!, verse);
            _onKept?.call();
            if (stale()) return;
            return _start(verse, replaced: true);
          }
          emit(
            state._now(
              AudioPlaybackStatus.failure,
              verse: verse,
              failure: const Failure(FailureKind.unexpected),
            ),
          );
        }
      case Err(:final failure):
        _urls.clear();
        emit(
          state._now(
            AudioPlaybackStatus.failure,
            verse: verse,
            failure: failure,
          ),
        );
    }
  }

  /// Has the verse after this one loaded while this one plays.
  Future<void> _prepareNext() async {
    if (_urls[state.verse] case final playing?) {
      if (await playing case Success(:final value)) {
        unawaited(_keep(state.verse!, value));
      }
    }
    if (isClosed) return;
    if (!hasNext) return;
    final request = _request;
    final next = VerseRef(state.verse!.sura, state.verse!.verse + 1);
    if (_urls.containsKey(next)) return;
    final result = await _url(next);
    if (isClosed || request != _request) return;
    switch (result) {
      case Success(:final value):
        final from = await _keep(next, value);
        if (isClosed || request != _request) return;
        if (from != value) _urls[next] = Future.value(Success(from));
        await _player.prepare(from);
      case Err():
        // Asked for again when its turn comes.
        unawaited(_urls.remove(next));
    }
  }

  /// Replays the verse that just failed, with the same reciter and sura bounds.
  Future<void> retry() {
    final verse = state.verse;
    if (verse == null || _reciterId == null) return Future.value();
    return _start(verse);
  }

  /// Goes on with another reciter, from the start of the verse being read; stops when there is none.
  Future<void> changeReciter(int? reciterId) {
    final verse = state.verse;
    if (verse == null || reciterId == _reciterId) return Future.value();
    if (reciterId == null) return stop();
    _reciterId = reciterId;
    _urls.clear();
    _heard = 0;
    return _start(verse);
  }

  /// The verse once more, from the recording already loaded.
  Future<void> _again() async {
    final request = ++_request;
    final verse = state.verse!;
    emit(
      state._now(
        AudioPlaybackStatus.loading,
        verse: verse,
        duration: state.duration,
      ),
    );
    try {
      await _player.seek(Duration.zero);
      await _player.resume();
    } on Object {
      if (!isClosed && request == _request) await _start(verse);
    }
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> pause() => _player.pause();

  Future<void> resume() => _player.resume();

  Future<void> stop() async {
    _request++;
    _urls.clear();
    _endSleep();
    await _player.stop();
    if (!isClosed) {
      emit(QuranAudioState(speed: state.speed, repeat: state.repeat));
    }
  }

  Future<void> setSpeed(double speed) async {
    emit(state.copyWith(speed: speed));
    await _player.setSpeed(speed);
  }

  void setRepeat(int times) {
    _heard = 0;
    emit(state.copyWith(repeat: times));
  }

  /// Stops after [minutes], once the verse being read then is finished; null turns it off.
  void sleepAfter(int? minutes) {
    _endSleep();
    if (minutes == null) return emit(state._sleeping(null, null));
    final time = Duration(minutes: minutes);
    _sleep = Timer(time, () {
      if (isClosed) return;
      _drowsy = true;
      if (state.status != AudioPlaybackStatus.playing) unawaited(stop());
    });
    emit(state._sleeping(minutes, DateTime.now().add(time)));
  }

  void _endSleep() {
    _sleep?.cancel();
    _sleep = null;
    _drowsy = false;
  }

  bool get hasPrevious =>
      state.verse != null && state.verse!.verse > _firstVerse;

  bool get hasNext => state.verse != null && state.verse!.verse < _lastVerse;

  Future<void> next() => hasNext ? _step(1) : Future.value();

  Future<void> previous() => hasPrevious ? _step(-1) : Future.value();

  Future<void> _step(int by) {
    _heard = 0;
    final verse = state.verse!;
    return _start(VerseRef(verse.sura, verse.verse + by));
  }

  void _onEngineState(QuranAudioEngineState engineState) {
    void show(AudioPlaybackStatus status) {
      if (state.status == AudioPlaybackStatus.failure || state.verse == null) {
        return;
      }
      emit(
        state._now(
          status,
          verse: state.verse,
          position: state.position,
          duration: state.duration,
        ),
      );
    }

    switch (engineState) {
      case QuranAudioEngineState.playing:
        show(AudioPlaybackStatus.playing);
        unawaited(_prepareNext());
      case QuranAudioEngineState.paused:
        // Between two files the engine is briefly ready without playing.
        if (state.status == AudioPlaybackStatus.playing) {
          show(AudioPlaybackStatus.paused);
        }
      case QuranAudioEngineState.completed:
        // The engine may say so more than once.
        if (state.status == AudioPlaybackStatus.playing) _finished();
      case QuranAudioEngineState.idle:
      case QuranAudioEngineState.loading:
        break; // handled explicitly by _start()'s own loading/failure emits
    }
  }

  void _finished() {
    _heard++;
    final again =
        state.repeat == QuranAudioState.endless || _heard < state.repeat;
    if (_drowsy) {
      unawaited(stop());
    } else if (again) {
      unawaited(_again());
    } else {
      unawaited(hasNext ? next() : stop());
    }
  }

  @override
  Future<void> close() async {
    _endSleep();
    await _engineSub.cancel();
    await _positionSub.cancel();
    await _durationSub.cancel();
    await _player.dispose();
    return super.close();
  }
}
