import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// Words to hear in one reading, by its own numbers.
typedef HeardWords = ({QuranRiwaya riwaya, VerseRef verse, WordSpan words});

class WordCompareState extends Equatable {
  const WordCompareState({this.loading = false, this.heard, this.failure});

  final bool loading;

  /// The reading being heard now.
  final QuranRiwaya? heard;
  final Failure? failure;

  bool get busy => loading || heard != null;

  @override
  List<Object?> get props => [loading, heard, failure];
}

/// Plays the same words in one reading, then in the other, in one voice.
class WordCompareCubit extends Cubit<WordCompareState> {
  WordCompareCubit(this._repository, this._player, this._library, this._words)
    : super(const WordCompareState()) {
    _engine = _player.stateStream.distinct().listen((engine) {
      if (engine == QuranAudioEngineState.completed) _next();
    });
  }

  final QuranContentRepository _repository;
  final QuranAudioPlayer _player;
  final RecitationLibrary _library;
  final List<HeardWords> _words;
  late final StreamSubscription<QuranAudioEngineState> _engine;

  /// Where each is on the device, once fetched.
  List<Uri>? _files;

  /// Which one is playing.
  int? _now;

  Future<void> listen() async {
    if (state.busy) return;
    emit(const WordCompareState(loading: true));
    final found = await Result.guard(
      () async => _files ??= await Future.wait(_words.map(_fetch)),
    );
    if (isClosed) return;
    switch (found) {
      case Success():
        await _play(0);
      case Err(:final failure):
        emit(WordCompareState(failure: failure));
    }
  }

  Future<Uri> _fetch(HeardWords heard) async =>
      switch (await _repository.wordAudioUrl(
        riwaya: heard.riwaya,
        verse: heard.verse,
        words: heard.words,
      )) {
        Success(:final value) => _library.borrow(
          SuraRecitations.sameVoice(heard.riwaya).$1,
          heard.verse,
          value,
        ),
        Err(:final failure) => throw failure,
      };

  void _next() {
    final now = _now;
    if (now == null || isClosed) return;
    if (now + 1 < _words.length) {
      unawaited(_play(now + 1));
    } else {
      _now = null;
      emit(const WordCompareState());
    }
  }

  Future<void> _play(int i) async {
    _now = i;
    emit(WordCompareState(heard: _words[i].riwaya));
    try {
      await _player.play(_files![i]);
    } on Object {
      _now = null;
      _files = null;
      if (!isClosed) {
        emit(const WordCompareState(failure: Failure(FailureKind.unexpected)));
      }
    }
  }

  @override
  Future<void> close() async {
    await _engine.cancel();
    await _player.dispose();
    return super.close();
  }
}
