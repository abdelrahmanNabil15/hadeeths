import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/state/verse_video_cubit.dart';

import '../../support/video_fakes.dart';

void main() {
  late Directory folder;
  late FakeVideoEncoder encoder;
  late FakeVerseVoiceSource voices;
  late InMemoryVideoLookStore store;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('verse_video_test');
    encoder = FakeVideoEncoder();
    voices = FakeVerseVoiceSource();
    store = InMemoryVideoLookStore();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  VerseVideoCubit make({bool voice = true, int words = 4}) {
    final cubit = VerseVideoCubit(
      sura: 2,
      verse: 3,
      versesInSura: 20,
      wordsOf: (verse, font) => [
        for (var i = 0; i < words; i++) '${font.name}${verse.verse}.$i',
      ],
      services: fakeVideoServices(
        folder,
        encoder: encoder,
        store: store,
        voices: voice ? voices : null,
      ),
      reciterId: 7,
      random: Random(1),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<Uint8List> frame(double t, int width, int height) async =>
      Uint8List(4);

  test('begins with the last look, and keeps each new one', () {
    store.look = const VideoLook(style: VideoStyle.sea);
    final cubit = make();
    expect(cubit.state.look.style, VideoStyle.sea);
    cubit.setLook(cubit.state.look.copyWith(font: VideoFont.amiri));
    expect(store.look.font, VideoFont.amiri);
    expect(cubit.state.timeline.words.first.text, 'amiri3.0');
  });

  test('a surprise is always another style', () {
    final cubit = make();
    for (var i = 0; i < 50; i++) {
      final before = cubit.state.look.style;
      cubit.surprise();
      expect(cubit.state.look.style, isNot(before));
      expect(cubit.state.look.style.isOccasion, isFalse);
    }
  });

  test('an occasion brings its own verses, and the others come back', () async {
    final cubit = make();
    const own = Passage(2, 4, 5);
    cubit.setVerses(4, 5);
    await cubit.prepareVoice();
    final look = cubit.state.look;
    // Beside the film on the screen it has its own words already.
    final friday = look.copyWith(style: VideoStyle.friday);
    expect(cubit.timelineOf(friday).words.first.text, 'mushaf56.0');
    expect(cubit.timelineOf(look), cubit.state.timeline);

    cubit.setLook(friday);
    expect(cubit.state.passage, const Passage(33, 56));
    expect(cubit.state.voice, isNull);
    await cubit.prepareVoice();
    expect(voices.asked.last.$2, const [VerseRef(33, 56)]);

    cubit.setLook(look.copyWith(style: VideoStyle.sea));
    expect(cubit.state.passage, own);
    expect(cubit.state.voice, isNull);
  });

  test('the verse chosen for an occasion is kept while the studio is open', () {
    final cubit = make();
    final look = cubit.state.look;
    cubit
      ..setLook(look.copyWith(style: VideoStyle.lastTen))
      ..setOccasionPassage(const Passage(44, 3))
      ..setLook(look.copyWith(style: VideoStyle.eidFitr))
      ..setLook(look.copyWith(style: VideoStyle.lastTen));
    expect(cubit.state.passage, const Passage(44, 3));
  });

  test('an occasion is never the style to begin with', () {
    store.look = const VideoLook(style: VideoStyle.sea);
    final cubit = make();
    cubit.setLook(
      cubit.state.look.copyWith(style: VideoStyle.friday, mood: VideoMood.warm),
    );
    expect(store.look.style, VideoStyle.sea);
    expect(store.look.mood, VideoMood.warm);
    store.look = const VideoLook(style: VideoStyle.friday);
    expect(make().state.look.style.isOccasion, isFalse);
    expect(make().state.passage, const Passage(2, 3));
  });

  test('the verses stop where the film would be too long', () {
    final cubit = make(words: 40);
    expect(cubit.furthest(3), 4);
    expect(cubit.furthest(20), 20);
    cubit.setVerses(3, 20);
    expect((cubit.state.first, cubit.state.last), (3, 4));
    cubit.setVerses(6, 5);
    expect((cubit.state.first, cubit.state.last), (6, 6));
  });

  test('the recitation is fetched once, and again for other verses', () async {
    final cubit = make();
    expect(await cubit.prepareVoice(), isTrue);
    expect(await cubit.prepareVoice(), isTrue);
    expect(voices.asked, hasLength(1));
    expect(cubit.state.voice!.path, '/voice/7.wav');
    cubit.setVerses(3, 4);
    expect(cubit.state.voice, isNull);
    await cubit.prepareVoice();
    expect(voices.asked.last.$2, hasLength(2));
    cubit.setReciter(9);
    expect(cubit.state.voice, isNull);
    await cubit.prepareVoice();
    expect(voices.asked.last.$1, 9);
  });

  test('a recitation that comes after a change is left', () async {
    final gate = Completer<void>();
    voices.gate = gate.future;
    final cubit = make();
    final asked = cubit.prepareVoice();
    expect(cubit.state.step, VideoStep.voice);
    cubit.setVerses(5, 5);
    expect(cubit.state.step, VideoStep.idle);
    gate.complete();
    expect(await asked, isFalse);
    expect(cubit.state.voice, isNull);
  });

  test('says when the recitation cannot be had', () async {
    voices.failure = Exception('offline');
    final cubit = make();
    expect(await cubit.prepareVoice(), isFalse);
    expect(cubit.state.problem, VideoProblem.voice);
    expect(cubit.state.busy, isFalse);
  });

  test('makes every frame of the film, with the sound', () async {
    final cubit = make();
    await cubit.prepareVoice();
    final path = await cubit.make(frame);
    expect(path, startsWith(folder.path));
    expect(encoder.size, (1080, 1920));
    expect(encoder.audio, '/voice/7.wav');
    expect(
      encoder.frames,
      (cubit.state.timeline.duration * VerseVideoCubit.fps).ceil(),
    );
    expect(encoder.finished, 1);
    expect(cubit.state.step, VideoStep.idle);
  });

  test('draws three frames at once, and writes them in order', () async {
    final cubit = make(voice: false);
    var under = 0, most = 0, asked = 0;
    final written = <int>[];
    encoder.onSent = (bytes) => written.add(bytes[0] | bytes[1] << 8);
    Future<Uint8List> slow(double t, int width, int height) async {
      asked++;
      most = math.max(most, ++under);
      final n = (t * VerseVideoCubit.fps).round();
      // Later ones are often ready first.
      await Future<void>.delayed(Duration(milliseconds: 2 - n % 3));
      under--;
      return Uint8List.fromList([n & 255, n >> 8]);
    }

    await cubit.make(slow);
    expect(most, 3);
    expect(written, List.generate(asked - 2, (i) => i));

    // Given up, it leaves none being drawn: the film they come from is let go of next.
    encoder.onFrame = (_) => cubit.cancel();
    expect(await cubit.make(slow), isNull);
    expect(under, 0);
  });

  test('a slow phone makes a smaller film, silent when asked', () async {
    final cubit = make();
    cubit.setLook(cubit.state.look.copyWith(voice: false));
    expect(await cubit.prepareVoice(), isTrue);
    expect(voices.asked, isEmpty);
    await cubit.make((t, width, height) async {
      if (width == 1080) {
        await Future<void>.delayed(const Duration(milliseconds: 160));
      }
      return Uint8List(4);
    });
    expect(encoder.size, (720, 1280));
    expect(encoder.audio, isNull);
  });

  test('can be given up, and says when it fails', () async {
    final cubit = make(voice: false);
    encoder.onFrame = (i) {
      if (i == 5) cubit.cancel();
    };
    expect(await cubit.make(frame), isNull);
    expect(encoder.cancelled, 1);
    expect(cubit.state.problem, isNull);
    encoder
      ..onFrame = null
      ..failAt = encoder.frames + 3;
    expect(await cubit.make(frame), isNull);
    expect(encoder.cancelled, 2);
    expect(encoder.finished, 0);
    expect(cubit.state.problem, VideoProblem.film);
  });

  test('closing clears the recitation away', () async {
    final cubit = make();
    await cubit.close();
    expect(voices.cleared, 1);
  });
}
