import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/verse_video/data/verse_voice_source_impl.dart';
import 'package:mynewapp/features/verse_video/data/video_look_store_impl.dart';
import 'package:mynewapp/features/verse_video/data/wav.dart';
import 'package:mynewapp/features/verse_video/data/word_timings_impl.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/quran_fakes.dart';
import '../../support/video_fakes.dart';

/// A second of a tone at [rate].
Wav _tone(int rate) => Wav(
  rate,
  Int16List.fromList([
    for (var i = 0; i < rate; i++) (math.sin(i * 0.2) * 9000).round(),
  ]),
);

class _Timings implements WordTimings {
  @override
  Future<List<(int, int)>?> of({
    required int reciterId,
    required VerseRef verse,
  }) async => verse.verse == 1 ? [(0, 500), (500, 900)] : null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Wav', () {
    test('reads what it writes, and refuses what is not sound', () {
      final wav = _tone(8000);
      final read = Wav.parse(wav.encode());
      expect(read.rate, 8000);
      expect(read.samples, wav.samples);
      expect(read.length, 1);
      expect(
        () => Wav.parse(Uint8List.fromList(List.filled(60, 1))),
        throwsFormatException,
      );
    });

    test('changes its rate, not its length', () {
      expect(_tone(8000).at(16000).length, closeTo(1, 0.01));
    });

    test('loudness rises with the voice and falls after it', () {
      final samples = Int16List(24000)..setAll(8000, _tone(8000).samples);
      final loudness = Wav(8000, samples).loudness(30);
      expect(loudness.first, 0);
      expect(loudness[55], greaterThan(0.8));
      expect(loudness.last, lessThan(loudness[55]));
      expect(loudness.every((v) => v >= 0 && v <= 1), isTrue);
    });
  });

  group('VerseVoiceSourceImpl', () {
    test('joins the verses, kept or borrowed, and cleans up', () async {
      final folder = Directory.systemTemp.createTempSync('voice_test');
      addTearDown(() {
        if (folder.existsSync()) folder.deleteSync(recursive: true);
      });
      final library = FakeRecitationLibrary();
      const kept = VerseRef(93, 1), other = VerseRef(93, 2);
      library.files[(7, kept)] = Uri.parse('https://example.test/1.mp3');
      final encoder = FakeVideoEncoder()..wav = _tone(8000).encode();
      final source = VerseVoiceSourceImpl(
        repository: FakeQuranContentRepository(),
        library: library,
        timings: _Timings(),
        encoder: encoder,
        folder: () async => folder,
      );
      final voice = await source.prepare(reciterId: 7, verses: [kept, other]);
      // With the separator of the computer the test runs on.
      expect(
        encoder.decoded.first.$1.replaceAll(r'\', '/'),
        contains('/kept/7/'),
      );
      expect(library.borrowed, hasLength(1));
      expect(voice.lengths, [1, 1]);
      expect(voice.times, [
        [(0.0, 0.5), (0.5, 0.9)],
        null,
      ]);
      expect(
        Wav.parse(File(voice.path).readAsBytesSync()).length,
        closeTo(
          VerseTimeline.lead + 2 + VerseTimeline.gap + VerseTimeline.tail,
          0.01,
        ),
      );
      // Only the joined file is left.
      expect(folder.listSync(), hasLength(1));
      await source.clear();
      expect(folder.existsSync(), isFalse);
      await source.clear();
    });

    test('makes three verses ready at once, and keeps their order', () async {
      final folder = Directory.systemTemp.createTempSync('voice_test');
      addTearDown(() => folder.deleteSync(recursive: true));
      final encoder = _UnevenEncoder();
      final voice =
          await VerseVoiceSourceImpl(
            repository: FakeQuranContentRepository(),
            library: FakeRecitationLibrary(),
            timings: _Timings(),
            encoder: encoder,
            folder: () async => folder,
          ).prepare(
            reciterId: 7,
            verses: [for (var n = 1; n <= 7; n++) VerseRef(93, n)],
          );
      expect(encoder.most, 3);
      expect(voice.lengths, [1, 2, 3, 4, 5, 6, 7]);
      expect(folder.listSync(), hasLength(1));
    });
  });

  group('word times', () {
    test('are taken in order, a missing word filled in', () {
      expect(
        WordTimingsImpl.inOrder({
          1: (0, 100),
          2: (90, 200),
          3: (200, 300),
          5: (320, 400),
          4: (300, 320),
        }),
        [(0, 100), (100, 200), (200, 300), (300, 320), (320, 400)],
      );
      expect(
        WordTimingsImpl.inOrder({
          1: (0, 100),
          2: (100, 200),
          4: (300, 400),
          5: (400, 500),
        }),
        [(0, 100), (100, 200), (200, 201), (300, 400), (400, 500)],
      );
    });

    test('are not trusted when many are missing or they go back', () {
      expect(WordTimingsImpl.inOrder({}), isNull);
      expect(WordTimingsImpl.inOrder({1: (0, 1), 5: (4, 5)}), isNull);
      expect(WordTimingsImpl.inOrder({1: (5000, 6000), 2: (100, 200)}), isNull);
    });
  });

  test(
    'the look is saved, bad values are ignored, and it is cleared',
    () async {
      SharedPreferences.setMockInitialValues({
        VideoLookStoreImpl.styleKey: 'gone',
        VideoLookStoreImpl.moodKey: 3,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = VideoLookStoreImpl(prefs);
      expect(store.load(), const VideoLook());
      const look = VideoLook(
        style: VideoStyle.silk,
        mood: VideoMood.oldFilm,
        frame: VideoFrame.band,
        ink: VideoInk.gold,
        font: VideoFont.amiri,
        voice: false,
      );
      await store.save(look);
      expect(store.load(), look);
      await store.clear();
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test(
    'Android takes the frames as they are, and says what went wrong',
    () async {
      const name = 'hadeeths/video/frames';
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final sent = <Uint8List>[];
      ByteData? reply = ByteData(1);
      messenger.setMockMessageHandler(name, (message) async {
        sent.add(Uint8List.sublistView(message!));
        return reply;
      });
      addTearDown(() => messenger.setMockMessageHandler(name, null));
      const encoder = ChannelVideoEncoder();
      await encoder.add(Uint8List.fromList([1, 2, 3, 4]));
      expect(sent.single, [1, 2, 3, 4]);
      reply = ByteData.sublistView(utf8.encode('disk full'));
      await expectLater(
        encoder.add(Uint8List(4)),
        throwsA(
          isA<PlatformException>().having((e) => e.message, 'why', 'disk full'),
        ),
      );
      reply = null;
      await expectLater(
        encoder.add(Uint8List(4)),
        throwsA(isA<PlatformException>()),
      );
    },
  );

  test('the encoder speaks to the phone over its channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('hadeeths/video');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const encoder = ChannelVideoEncoder();
    await encoder.decode(from: 'a', to: 'b');
    await encoder.start(path: 'p', width: 2, height: 4, fps: 24, audio: 'b');
    await encoder.add(Uint8List(32));
    await encoder.finish();
    await encoder.cancel();
    expect(
      [for (final call in calls) call.method],
      ['decode', 'start', 'add', 'finish', 'cancel'],
    );
    expect(calls[1].arguments, {
      'path': 'p',
      'width': 2,
      'height': 4,
      'fps': 24,
      'audio': 'b',
    });
    expect(calls[2].arguments, isA<Uint8List>());
  });
}

/// Gives each part as many seconds as its place says, the earlier ones last.
class _UnevenEncoder extends FakeVideoEncoder {
  int under = 0, most = 0;

  @override
  Future<void> decode({required String from, required String to}) async {
    if (++under > most) most = under;
    final place = int.parse(RegExp(r'_(\d+)\.wav$').firstMatch(to)![1]!);
    await Future<void>.delayed(Duration(milliseconds: 20 - place * 2));
    File(
      to,
    ).writeAsBytesSync(Wav(8000, Int16List(8000 * (place + 1))).encode());
    under--;
  }
}
