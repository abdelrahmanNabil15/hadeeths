import 'dart:io';
import 'dart:typed_data';

import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/core/share/video_sharer.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

class InMemoryVideoLookStore implements VideoLookStore {
  InMemoryVideoLookStore([this.look = const VideoLook()]);

  VideoLook look;

  @override
  VideoLook load() => look;
  @override
  Future<void> save(VideoLook look) async => this.look = look;
  @override
  Future<void> clear() async => look = const VideoLook();
}

/// Writes down what it was asked, and makes no film.
class FakeVideoEncoder implements VideoEncoder {
  final decoded = <(String, String)>[];
  (int, int)? size;
  String? audio;
  int frames = 0;
  int finished = 0;
  int cancelled = 0;

  /// What a decoded recording is written as.
  Uint8List? wav;

  /// Throws at this frame.
  int? failAt;
  void Function(int frame)? onFrame;
  void Function(Uint8List frame)? onSent;

  @override
  Future<void> decode({required String from, required String to}) async {
    decoded.add((from, to));
    if (wav case final wav?) File(to).writeAsBytesSync(wav);
  }

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    String? audio,
  }) async {
    size = (width, height);
    this.audio = audio;
  }

  @override
  Future<void> add(Uint8List frame) async {
    if (frames == failAt) throw const FileSystemException('disk full');
    frames++;
    onSent?.call(frame);
    onFrame?.call(frames - 1);
  }

  @override
  Future<void> finish() async => finished++;
  @override
  Future<void> cancel() async => cancelled++;
}

class FakeVideoSharer implements VideoSharer {
  final shared = <(String, String)>[];

  @override
  Future<void> shareVideo(String path, {required String text}) async =>
      shared.add((path, text));

  bool saves = true;
  final saved = <String>[];

  /// Thrown by the next saves while set.
  Exception? failure;

  @override
  Future<bool> canSave() async => saves;

  @override
  Future<void> saveVideo(String path) async {
    if (failure case final failure?) throw failure;
    saved.add(path);
  }
}

/// Two seconds a verse, or [failure].
class FakeVerseVoiceSource implements VerseVoiceSource {
  Exception? failure;
  Future<void>? gate;
  final asked = <(int, List<VerseRef>)>[];
  int cleared = 0;

  @override
  Future<VerseVoice> prepare({
    required int reciterId,
    required List<VerseRef> verses,
  }) async {
    asked.add((reciterId, verses));
    await gate;
    if (failure case final failure?) throw failure;
    return VerseVoice(
      path: '/voice/$reciterId.wav',
      lengths: [for (final _ in verses) 2],
      times: [for (final _ in verses) null],
      loudness: const [0, 0.5, 1],
    );
  }

  @override
  Future<void> clear() async => cleared++;
}

VerseVideoServices fakeVideoServices(
  Directory folder, {
  FakeVideoEncoder? encoder,
  FakeVideoSharer? sharer,
  VideoLookStore? store,
  VerseVoiceSource? voices,
  QuranAudioPlayer Function()? player,
  OccasionDay? day,
}) => VerseVideoServices(
  encoder: encoder ?? FakeVideoEncoder(),
  sharer: sharer ?? FakeVideoSharer(),
  store: store ?? InMemoryVideoLookStore(),
  folder: () async => folder,
  voices: voices,
  player: player,
  occasionDay: day == null ? null : () async => day,
);
