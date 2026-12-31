import 'dart:io';

import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/core/share/video_sharer.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

/// What the video studio works with, in one piece.
class VerseVideoServices {
  const VerseVideoServices({
    required this.encoder,
    required this.sharer,
    required this.store,
    required this.folder,
    this.voices,
    this.player,
    this.occasionDay,
  });

  final VideoEncoder encoder;
  final VideoSharer sharer;
  final VideoLookStore store;

  /// Where a film is written; its own, and temporary.
  final Future<Directory> Function() folder;

  /// Null where recitation is switched off: films are then silent.
  final VerseVoiceSource? voices;
  final QuranAudioPlayer Function()? player;

  /// Where today stands among the occasions, by the user's own Hijri choices.
  final Future<OccasionDay> Function()? occasionDay;
}
