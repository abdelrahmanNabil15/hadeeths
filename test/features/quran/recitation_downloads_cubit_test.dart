import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/features/quran/data/prefs_recitation_downloads_store.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/quran_fakes.dart';

void main() {
  late FakeRecitationLibrary library;
  late FakeQuranContentRepository repository;
  late InMemoryRecitationDownloadsStore store;
  late bool? metered;
  late RecitationDownloadsCubit cubit;

  RecitationDownloadsCubit build() => RecitationDownloadsCubit(
    library: library,
    repository: repository,
    store: store,
    metered: () async => metered,
  );

  setUp(() {
    library = FakeRecitationLibrary();
    repository = FakeQuranContentRepository();
    store = InMemoryRecitationDownloadsStore();
    metered = false;
    cubit = build();
  });
  tearDown(() => cubit.close());

  Future<void> until(DownloadStatus status) async {
    if (cubit.state.status == status) return;
    await cubit.stream
        .firstWhere((s) => s.status == status)
        .timeout(const Duration(seconds: 5));
  }

  test(
    'a sura is downloaded verse by verse when that is all there is',
    () async {
      await cubit.start();
      cubit.downloadSura(1, 112);
      await until(DownloadStatus.idle);
      expect(cubit.state.isWhole(1, 112), isTrue);
      expect(repository.recitationCalls, 4);
      expect(store.queue, isEmpty);
    },
  );

  test('a sura in another reading is whole with its own verses', () async {
    final warsh = SuraRecitations.all
        .firstWhere((r) => r.riwaya == QuranRiwaya.warsh)
        .id;
    await cubit.start();
    cubit.downloadSura(warsh, 101);
    await until(DownloadStatus.idle);
    // Eleven verses in Hafs.
    expect(cubit.state.of(warsh).verses[101], 10);
    expect(cubit.state.isWhole(warsh, 101), isTrue);
  });

  test('one request is enough where the source lists a whole sura', () async {
    repository.suraUrls = (id, sura) => {
      for (var v = 1; v <= RecitationSizes.versesIn(sura); v++)
        VerseRef(sura, v): placeholderRecitationUrl(id, VerseRef(sura, v)),
    };
    await cubit.start();
    cubit.downloadSura(1, 112);
    await until(DownloadStatus.idle);
    expect(cubit.state.isWhole(1, 112), isTrue);
    expect(repository.recitationCalls, 0);
  });

  test('the whole mushaf is every sura not yet here', () async {
    await cubit.start();
    cubit.downloadSura(1, 112);
    await until(DownloadStatus.idle);
    library.gate = Completer();
    cubit.downloadMushaf(1);
    expect(cubit.state.queue, hasLength(113));
    expect(cubit.state.isQueued(1, 112), isFalse);
    expect(store.queue, hasLength(113));
    cubit.cancel(1);
    library.gate!.complete();
    expect(cubit.state.status, DownloadStatus.idle);
    expect(store.queue, isEmpty);
  });

  test('suras a reciter does not have are not asked for', () async {
    await cubit.start();
    library.gate = Completer();
    cubit.downloadMushaf(100184);
    expect(cubit.state.queue, hasLength(112));
    expect(cubit.state.isQueued(100184, 16), isFalse);
    cubit.cancel(100184);
    library.gate!.complete();
  });

  test('waits for Wi-Fi unless mobile data is allowed', () async {
    metered = true;
    await cubit.start();
    cubit.downloadSura(1, 112);
    await until(DownloadStatus.waitingForWifi);
    expect(library.files, isEmpty);
    cubit.setMobileData(on: true);
    await until(DownloadStatus.idle);
    expect(cubit.state.isWhole(1, 112), isTrue);
  });

  test('a pause keeps the queue, and it goes on from there', () async {
    await cubit.start();
    library.gate = Completer();
    cubit
      ..downloadSura(1, 112)
      ..pause();
    library.gate!.complete();
    await pumpEventQueue();
    expect(cubit.state.status, DownloadStatus.paused);
    expect(cubit.state.queue, isNotEmpty);
    cubit.resume();
    await until(DownloadStatus.idle);
    expect(cubit.state.isWhole(1, 112), isTrue);
  });

  test('no connection waits, and tries again when woken', () async {
    library.failure = const Failure(FailureKind.noConnection);
    await cubit.start();
    cubit.downloadSura(1, 112);
    await until(DownloadStatus.waitingForConnection);
    library.failure = null;
    cubit.wake();
    await until(DownloadStatus.idle);
    expect(cubit.state.isWhole(1, 112), isTrue);
  });

  test('a full device says so', () async {
    library.failure = const RecitationStorageException();
    await cubit.start();
    cubit.downloadSura(1, 112);
    await until(DownloadStatus.storageFull);
    expect(cubit.state.queue, hasLength(1));
  });

  test('what was left goes on the next time', () async {
    store.queue = const [RecitationJob(1, 112)];
    await cubit.start();
    await until(DownloadStatus.idle);
    expect(cubit.state.isWhole(1, 112), isTrue);
  });

  test('a verse alone, then removed with the rest of its reciter', () async {
    await cubit.start();
    cubit.downloadVerse(1, const VerseRef(2, 255));
    await until(DownloadStatus.idle);
    expect(cubit.state.of(1).verses, {2: 1});
    expect(cubit.state.isWhole(1, 2), isFalse);
    await cubit.remove(1);
    expect(cubit.state.kept, isEmpty);
  });

  test('erasing forgets the files, the queue and the choices', () async {
    await cubit.start();
    cubit
      ..setKeepListened(on: true)
      ..downloadSura(1, 112);
    await until(DownloadStatus.idle);
    library.gate = Completer();
    cubit.downloadSura(1, 113);
    await pumpEventQueue();
    final erased = cubit.eraseAll();
    library.gate!.complete();
    await erased;
    expect(library.files, isEmpty);
    expect(store.queue, isEmpty);
    expect(cubit.state, const RecitationDownloadsState());
  });

  group('once a week, what is kept is compared with the source', () {
    Map<VerseRef, Uri> urls(int id, int sura, [String version = '']) => {
      for (var v = 1; v <= RecitationSizes.versesIn(sura); v++)
        VerseRef(sura, v): Uri.parse('https://example.test/$version$sura/$v'),
    };

    test('a replaced recording is downloaded again', () async {
      for (final MapEntry(:key, :value) in urls(1, 112).entries) {
        library.files[(1, key)] = value;
      }
      repository.suraUrls = (id, sura) => urls(id, sura, 'new');
      await cubit.start();
      await pumpEventQueue(times: 200);
      expect(
        library.files[(1, const VerseRef(112, 1))].toString(),
        contains('new'),
      );
      expect(cubit.state.isWhole(1, 112), isTrue);
      expect(store.checkedAt, isNotNull);
    });

    test('a reciter it no longer has is removed', () async {
      library.files[(99, const VerseRef(1, 1))] = Uri.parse('https://x.test');
      await cubit.start();
      await pumpEventQueue();
      expect(library.files, isEmpty);
    });

    test('nothing changes when the source cannot say', () async {
      library.files[(1, const VerseRef(1, 1))] = Uri.parse('https://x.test');
      await cubit.start();
      await pumpEventQueue();
      expect(library.files, hasLength(1));
      expect(store.checkedAt, isNull);
    });
  });

  test('the choices and the queue are saved', () async {
    SharedPreferences.setMockInitialValues({
      'recitations.queue': ['7:2', 'nonsense', '7:300', '7:2:255'],
    });
    final prefs = await SharedPreferences.getInstance();
    final saved = PrefsRecitationDownloadsStore(prefs);
    expect(saved.keepListened, isFalse);
    expect(saved.mobileData, isFalse);
    expect(saved.checkedAt, isNull);
    const queue = [RecitationJob(7, 2), RecitationJob(7, 2, verse: 255)];
    expect(saved.queue, queue);
    await saved.setKeepListened(true);
    await saved.setMobileData(true);
    await saved.setQueue(queue);
    final at = DateTime(2026, 12, 24);
    await saved.setCheckedAt(at);
    expect(saved.keepListened && saved.mobileData, isTrue);
    expect(saved.queue, queue);
    expect(saved.checkedAt, at);
    await saved.clear();
    expect(prefs.getKeys(), isEmpty);
  });

  test('sizes add up', () {
    var verses = 0;
    var bytes = 0;
    for (var sura = 1; sura <= RecitationSizes.suras; sura++) {
      verses += RecitationSizes.versesIn(sura);
      bytes += RecitationSizes.sura(7, sura)!;
    }
    expect(verses, RecitationSizes.allVerses);
    expect(bytes, closeTo(RecitationSizes.mushaf(7)!, 200));
    expect(RecitationSizes.sura(999, 1), isNull);
  });
}
