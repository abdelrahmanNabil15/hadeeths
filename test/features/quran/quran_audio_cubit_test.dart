import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_audio_cubit.dart';

import '../../support/quran_fakes.dart';

void main() {
  group('with a library on the device', () {
    late FakeRecitationLibrary library;
    late FakeQuranContentRepository repo;
    late FakeQuranAudioPlayer player;
    const one = VerseRef(1, 1);
    const two = VerseRef(1, 2);
    setUp(() {
      library = FakeRecitationLibrary();
      repo = FakeQuranContentRepository();
      player = FakeQuranAudioPlayer();
    });
    Future<QuranAudioCubit> play({required bool keep}) async {
      final cubit = QuranAudioCubit(
        repo,
        player,
        library: library,
        keepListened: () => keep,
      );
      addTearDown(cubit.close);
      await cubit.play(reciterId: 1, verse: one, firstVerse: 1, lastVerse: 7);
      await pumpEventQueue();
      return cubit;
    }

    test('a verse on the device is played from there', () async {
      library.files[(1, one)] = Uri();
      await play(keep: false);
      expect(player.playedUrls.single, FakeRecitationLibrary.file(1, one));
      expect(repo.recitationCalls, 1); // the one after it
      expect(library.files, hasLength(1));
    });

    test('what is listened to is kept when the user chose so', () async {
      await play(keep: true);
      expect(library.files.keys, containsAll([(1, one), (1, two)]));
      expect(player.prepared.single, FakeRecitationLibrary.file(1, two));
    });

    test('and played from the source when it cannot be kept', () async {
      library.failure = const RecitationStorageException();
      final cubit = await play(keep: true);
      expect(player.prepared.single, placeholderRecitationUrl(1, two));
      expect(cubit.state.status, AudioPlaybackStatus.playing);
    });

    group('out of a recording of the whole sura', () {
      setUp(() {
        repo.verseUrl = (id, verse) => AudioPiece(
          Uri.parse('https://x.test/1.mp3'),
          verse.verse * 1000,
          verse.verse * 1000 + 900,
        ).address;
      });

      test('only the part of the verse is fetched, then played', () async {
        final cubit = await play(keep: false);
        expect(player.playedUrls.single.path, '/borrowed/1/1:1.mp3');
        expect(library.borrowed, hasLength(2));
        expect(library.files, isEmpty);
        expect(cubit.state.status, AudioPlaybackStatus.playing);
      });

      test('it is kept when the user chose so', () async {
        await play(keep: true);
        expect(library.files, hasLength(2));
        expect(library.borrowed, isEmpty);
      });

      test('one that will not play fails instead of trying forever', () async {
        player.failPlay = true;
        final cubit = await play(keep: true);
        expect(cubit.state.status, AudioPlaybackStatus.failure);
      });
    });

    test('a damaged file gives way to the source', () async {
      library.files[(1, one)] = Uri();
      player.failPlay = true;
      final cubit = await play(keep: false);
      expect(library.files, isEmpty);
      expect(repo.recitationCalls, 1);
      expect(cubit.state.status, AudioPlaybackStatus.failure);
    });
  });

  group('play', () {
    test('resolves the url through the repository and plays it', () async {
      final repo = FakeQuranContentRepository();
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(repo, player);
      const verse = VerseRef(1, 1);

      await cubit.play(reciterId: 1, verse: verse, firstVerse: 1, lastVerse: 7);
      // The next verse is made ready too, so it follows without a wait.
      await Future<void>.delayed(Duration.zero);
      expect(
        player.prepared.single,
        placeholderRecitationUrl(1, const VerseRef(1, 2)),
      );
      expect(repo.recitationCalls, 2);
      expect(player.playedUrls.single, placeholderRecitationUrl(1, verse));
      expect(cubit.state.status, AudioPlaybackStatus.playing);
      expect(cubit.state.verse, verse);
    });

    test('a resolution failure is reported, not thrown', () async {
      final repo = FakeQuranContentRepository(failRecitation: true);
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(repo, player);

      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
      expect(cubit.state.status, AudioPlaybackStatus.failure);
      expect(cubit.state.failure?.kind, FailureKind.server);
      expect(player.playedUrls, isEmpty);
    });

    test('a player failure is reported as unexpected', () async {
      final repo = FakeQuranContentRepository();
      final player = FakeQuranAudioPlayer()..failPlay = true;
      final cubit = QuranAudioCubit(repo, player);

      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
      expect(cubit.state.status, AudioPlaybackStatus.failure);
      expect(cubit.state.failure?.kind, FailureKind.unexpected);
    });

    test('starting a new verse replaces whatever was playing', () async {
      final repo = FakeQuranContentRepository();
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(repo, player);

      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 2),
        firstVerse: 1,
        lastVerse: 7,
      );
      expect(cubit.state.verse, const VerseRef(1, 2));
      expect(player.playedUrls, hasLength(2));
    });
  });

  group('pause and resume', () {
    test('pause stops the player and the state reflects it', () async {
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );

      await cubit.pause();
      expect(player.pauseCalls, 1);
      expect(cubit.state.status, AudioPlaybackStatus.paused);

      await cubit.resume();
      expect(player.resumeCalls, 1);
      expect(cubit.state.status, AudioPlaybackStatus.playing);
    });
  });

  group('stop', () {
    test('resets to idle and stops the player', () async {
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );

      await cubit.stop();
      expect(player.stopCalls, 1);
      expect(cubit.state.status, AudioPlaybackStatus.idle);
      expect(cubit.state.verse, isNull);
    });
  });

  group('next and previous', () {
    test('hasNext/hasPrevious respect the sura bounds', () async {
      final cubit = QuranAudioCubit(
        FakeQuranContentRepository(),
        FakeQuranAudioPlayer(),
      );
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 3,
      );
      expect(cubit.hasPrevious, isFalse);
      expect(cubit.hasNext, isTrue);

      await cubit.next();
      expect(cubit.state.verse, const VerseRef(1, 2));
      expect(cubit.hasPrevious, isTrue);
      expect(cubit.hasNext, isTrue);

      await cubit.next();
      expect(cubit.state.verse, const VerseRef(1, 3));
      expect(cubit.hasNext, isFalse);

      // At the last verse, next() is a no-op.
      await cubit.next();
      expect(cubit.state.verse, const VerseRef(1, 3));
    });

    test('previous() is a no-op before the first verse', () async {
      final cubit = QuranAudioCubit(
        FakeQuranContentRepository(),
        FakeQuranAudioPlayer(),
      );
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 3,
      );
      await cubit.previous();
      expect(cubit.state.verse, const VerseRef(1, 1));
    });
  });

  group('auto-advance on completion', () {
    test('a finished verse advances to the next one on its own', () async {
      final repo = FakeQuranContentRepository();
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(repo, player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 3,
      );

      player.complete();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.verse, const VerseRef(1, 2));
      expect(cubit.state.status, AudioPlaybackStatus.playing);
    });

    test('finishing the last verse of the sura stops instead', () async {
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 3),
        firstVerse: 1,
        lastVerse: 3,
      );

      player.complete();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, AudioPlaybackStatus.idle);
      expect(player.stopCalls, 1);
    });
  });

  group('retry', () {
    test(
      'replays the same verse, reciter and bounds that just failed',
      () async {
        final repo = FakeQuranContentRepository(failRecitation: true);
        final player = FakeQuranAudioPlayer();
        final cubit = QuranAudioCubit(repo, player);
        await cubit.play(
          reciterId: 1,
          verse: const VerseRef(1, 1),
          firstVerse: 1,
          lastVerse: 7,
        );
        expect(cubit.state.status, AudioPlaybackStatus.failure);

        repo.failRecitation = false;
        await cubit.retry();
        expect(cubit.state.status, AudioPlaybackStatus.playing);
        expect(
          player.playedUrls.single,
          placeholderRecitationUrl(1, const VerseRef(1, 1)),
        );
      },
    );
  });

  group('position and duration', () {
    test('tick through to the state', () async {
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
      expect(cubit.state.duration, const Duration(seconds: 10));

      player.emitPosition(const Duration(seconds: 3));
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.position, const Duration(seconds: 3));
    });
  });

  group('repeat, speed, seek and reciter', () {
    late FakeQuranContentRepository repo;
    late FakeQuranAudioPlayer player;
    late QuranAudioCubit cubit;

    setUp(() async {
      repo = FakeQuranContentRepository();
      player = FakeQuranAudioPlayer();
      cubit = QuranAudioCubit(repo, player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
    });
    tearDown(() => cubit.close());

    Future<void> finish() async {
      player.complete();
      await Future<void>.delayed(Duration.zero);
    }

    test('a verse is heard as many times as chosen, then the next', () async {
      cubit.setRepeat(3);
      await finish();
      await finish();
      expect(cubit.state.verse, const VerseRef(1, 1));
      expect(cubit.state.status, AudioPlaybackStatus.playing);
      // From the start of the recording it already has.
      expect(player.playedUrls, hasLength(1));
      expect(player.seeks, [Duration.zero, Duration.zero]);

      await finish();
      expect(cubit.state.verse, const VerseRef(1, 2));
      await finish();
      expect(cubit.state.verse, const VerseRef(1, 2));
    });

    test('without an end, the verse goes on until told otherwise', () async {
      cubit.setRepeat(QuranAudioState.endless);
      for (var i = 0; i < 8; i++) {
        await finish();
      }
      expect(cubit.state.verse, const VerseRef(1, 1));
      cubit.setRepeat(1);
      await finish();
      expect(cubit.state.verse, const VerseRef(1, 2));
    });

    test('an engine that says twice it has finished skips no verse', () async {
      player
        ..complete()
        ..complete();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.verse, const VerseRef(1, 2));
    });

    test('speed reaches the player and is kept from verse to verse', () async {
      await cubit.setSpeed(1.25);
      expect(player.speed, 1.25);
      await cubit.next();
      expect(cubit.state.speed, 1.25);
      await cubit.stop();
      expect(cubit.state.speed, 1.25);
    });

    test('seek moves within the verse', () async {
      await cubit.seek(const Duration(seconds: 4));
      expect(player.seeks, [const Duration(seconds: 4)]);
    });

    test('another reciter goes on with the same verse', () async {
      await cubit.next();
      await cubit.changeReciter(1);
      expect(player.playedUrls, hasLength(2));
      await cubit.changeReciter(2);
      expect(
        player.playedUrls.last,
        placeholderRecitationUrl(2, const VerseRef(1, 2)),
      );
      await cubit.changeReciter(null);
      expect(cubit.state.verse, isNull);
    });
  });

  group('sleep timer', () {
    // `testWidgets` for its clock: the timer runs without waiting for it.
    Future<(QuranAudioCubit, FakeQuranAudioPlayer)> listening() async {
      final player = FakeQuranAudioPlayer();
      final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
      await cubit.play(
        reciterId: 1,
        verse: const VerseRef(1, 1),
        firstVerse: 1,
        lastVerse: 7,
      );
      return (cubit, player);
    }

    testWidgets('lets the verse finish, then stops', (tester) async {
      final (cubit, player) = await listening();
      cubit.sleepAfter(15);
      expect(cubit.state.sleepMinutes, 15);
      expect(cubit.state.sleepAt, isNotNull);
      await tester.pump(const Duration(minutes: 15));
      expect(cubit.state.status, AudioPlaybackStatus.playing);
      player.complete();
      await tester.pump();
      expect(cubit.state.status, AudioPlaybackStatus.idle);
      expect(cubit.state.sleepMinutes, isNull);
    });

    testWidgets('stops at once when paused', (tester) async {
      final (cubit, _) = await listening();
      cubit.sleepAfter(15);
      await cubit.pause();
      await tester.pump(const Duration(minutes: 15));
      expect(cubit.state.status, AudioPlaybackStatus.idle);
    });

    testWidgets('turned off, it stops nothing', (tester) async {
      final (cubit, player) = await listening();
      cubit
        ..sleepAfter(15)
        ..sleepAfter(null);
      await tester.pump(const Duration(hours: 1));
      player.complete();
      await tester.pump();
      expect(cubit.state.verse, const VerseRef(1, 2));
    });
  });

  test('close disposes the player', () async {
    final player = FakeQuranAudioPlayer();
    final cubit = QuranAudioCubit(FakeQuranContentRepository(), player);
    await cubit.close();
    expect(player.disposeCalls, 1);
  });
}
