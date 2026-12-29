import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

enum DownloadStatus {
  /// Nothing left to download.
  idle,
  running,

  /// Stopped by the user.
  paused,

  /// Goes on by itself with a connection that is not paid for by the megabyte.
  waitingForWifi,

  /// Goes on by itself when the source can be reached.
  waitingForConnection,

  /// The device would not take the files.
  storageFull,
}

class RecitationDownloadsState extends Equatable {
  const RecitationDownloadsState({
    this.kept = const {},
    this.queue = const [],
    this.status = DownloadStatus.idle,
    this.keepListened = false,
    this.mobileData = false,
  });

  /// What is on the device, by reciter.
  final Map<int, KeptRecitation> kept;

  /// What is still to be downloaded; the first is the one in hand.
  final List<RecitationJob> queue;
  final DownloadStatus status;
  final bool keepListened;
  final bool mobileData;

  KeptRecitation of(int reciterId) => kept[reciterId] ?? KeptRecitation.none;

  int get bytes => kept.values.fold(0, (sum, k) => sum + k.bytes);

  bool isWhole(int reciterId, int sura) =>
      (of(reciterId).verses[sura] ?? 0) >=
      RecitationSizes.versesBy(reciterId, sura);

  /// How much of [sura] is on the device, 0 to 1.
  double progress(int reciterId, int sura) =>
      ((of(reciterId).verses[sura] ?? 0) /
              RecitationSizes.versesBy(reciterId, sura))
          .clamp(0, 1);

  bool isQueued(int reciterId, [int? sura]) => queue.any(
    (job) =>
        job.reciterId == reciterId &&
        job.verse == null &&
        (sura == null || job.sura == sura),
  );

  RecitationDownloadsState copyWith({
    Map<int, KeptRecitation>? kept,
    List<RecitationJob>? queue,
    DownloadStatus? status,
    bool? keepListened,
    bool? mobileData,
  }) => RecitationDownloadsState(
    kept: kept ?? this.kept,
    queue: queue ?? this.queue,
    status: status ?? this.status,
    keepListened: keepListened ?? this.keepListened,
    mobileData: mobileData ?? this.mobileData,
  );

  @override
  List<Object?> get props => [kept, queue, status, keepListened, mobileData];
}

/// Downloads recitations, a sura after another, while the app is open. What is left is remembered,
/// and goes on the next time.
class RecitationDownloadsCubit extends Cubit<RecitationDownloadsState> {
  RecitationDownloadsCubit({
    required this.library,
    required this.repository,
    required this.store,
    required this.metered,
    this.now = DateTime.now,
  }) : super(
         RecitationDownloadsState(
           keepListened: store.keepListened,
           mobileData: store.mobileData,
         ),
       );

  final RecitationLibrary library;
  final QuranContentRepository repository;
  final RecitationDownloadsStore store;

  /// Whether the connection in use is paid for by the megabyte; null when unknown.
  final Future<bool?> Function() metered;
  final DateTime Function() now;

  /// Verses downloaded side by side.
  static const _lanes = 4;
  static const _retry = Duration(seconds: 30);
  static const _checkEvery = Duration(days: 7);

  Timer? _timer;
  Future<void>? _running;

  /// Counts changes to the queue that end what is in hand.
  int _turn = 0;

  Future<void> start() async {
    try {
      await library.open();
    } on Object {
      return emit(state.copyWith(status: DownloadStatus.storageFull));
    }
    if (isClosed) return;
    emit(state.copyWith(kept: library.kept, queue: store.queue));
    resume();
    unawaited(_checkKept());
  }

  /// Tries again now: the app is back in front, or the user asked.
  void wake() {
    if (state.status != DownloadStatus.paused) _run();
  }

  void downloadSura(int reciterId, int sura) =>
      _add([RecitationJob(reciterId, sura)]);

  void downloadMushaf(int reciterId) => _add([
    for (var sura = 1; sura <= RecitationSizes.suras; sura++)
      if (!state.isWhole(reciterId, sura) &&
          !SuraRecitations.missing(reciterId).contains(sura))
        RecitationJob(reciterId, sura),
  ]);

  /// A single verse goes before the suras waiting.
  void downloadVerse(int reciterId, VerseRef verse) => _add([
    RecitationJob(reciterId, verse.sura, verse: verse.verse),
  ], first: true);

  void _add(List<RecitationJob> jobs, {bool first = false}) {
    final more = [
      for (final job in jobs)
        if (!state.queue.contains(job)) job,
    ];
    if (more.isEmpty) return resume();
    _setQueue(first ? [...more, ...state.queue] : [...state.queue, ...more]);
    if (first) _turn++;
    resume();
  }

  void _setQueue(List<RecitationJob> queue) {
    emit(state.copyWith(queue: List.unmodifiable(queue)));
    unawaited(store.setQueue(queue).catchError((Object _) {}));
  }

  void pause() {
    _turn++;
    _timer?.cancel();
    emit(state.copyWith(status: DownloadStatus.paused));
  }

  void resume() {
    emit(
      state.copyWith(
        status: state.queue.isEmpty
            ? DownloadStatus.idle
            : DownloadStatus.running,
      ),
    );
    _run();
  }

  /// Takes a reciter, or one sura, off the queue; what is already on the device stays.
  void cancel(int reciterId, {int? sura}) {
    _turn++;
    _setQueue([
      for (final job in state.queue)
        if (job.reciterId != reciterId || sura != null && job.sura != sura) job,
    ]);
    if (state.queue.isEmpty) {
      _timer?.cancel();
      emit(state.copyWith(status: DownloadStatus.idle));
    } else {
      wake();
    }
  }

  Future<void> remove(int reciterId, {int? sura}) async {
    cancel(reciterId, sura: sura);
    // A verse in hand would otherwise come after the rest is gone.
    if (state.queue.isEmpty) await _running;
    await library.remove(reciterId, sura: sura);
    refresh();
  }

  void setKeepListened({required bool on}) {
    emit(state.copyWith(keepListened: on));
    unawaited(store.setKeepListened(on).catchError((Object _) => on));
  }

  void setMobileData({required bool on}) {
    emit(state.copyWith(mobileData: on));
    unawaited(store.setMobileData(on).catchError((Object _) => on));
    wake();
  }

  /// Shows what the library has now, after something else changed it.
  void refresh() {
    if (!isClosed) emit(state.copyWith(kept: library.kept));
  }

  /// Forgets everything: files, queue and choices.
  Future<void> eraseAll() async {
    _turn++;
    _timer?.cancel();
    emit(state.copyWith(queue: const [], status: DownloadStatus.idle));
    await _running;
    await library.clear();
    await store.clear();
    if (!isClosed) emit(const RecitationDownloadsState());
  }

  void _run() {
    _timer?.cancel();
    if (isClosed || _running != null || state.queue.isEmpty) return;
    _running = _work().whenComplete(() {
      _running = null;
      // Something was asked for while the last of the work was ending.
      if (state.status == DownloadStatus.running) _run();
    });
  }

  Future<void> _work() async {
    while (!isClosed &&
        state.status != DownloadStatus.paused &&
        state.queue.isNotEmpty) {
      final turn = _turn;
      final job = state.queue.first;
      final stopped = await _download(job, () => isClosed || turn != _turn);
      if (isClosed) return;
      if (turn != _turn) continue;
      if (stopped != null) {
        emit(state.copyWith(status: stopped));
        if (stopped != DownloadStatus.storageFull) {
          _timer = Timer(_retry, wake);
        }
        return;
      }
      _setQueue(state.queue.skip(1).toList());
    }
    if (!isClosed && state.queue.isEmpty) {
      emit(state.copyWith(status: DownloadStatus.idle));
    }
  }

  /// Null when [job] is done or no longer wanted; otherwise why it stopped.
  Future<DownloadStatus?> _download(
    RecitationJob job,
    bool Function() stale,
  ) async {
    final id = job.reciterId;
    final verses = [
      if (job.verse case final verse?)
        VerseRef(job.sura, verse)
      else
        for (var v = 1; v <= RecitationSizes.versesBy(id, job.sura); v++)
          VerseRef(job.sura, v),
    ].where((v) => library.find(id, v) == null).toList();
    if (verses.isEmpty) return null;
    if (!await _mayDownload()) return DownloadStatus.waitingForWifi;
    if (stale()) return null;
    emit(state.copyWith(status: DownloadStatus.running));

    final known = job.verse == null
        ? switch (await repository.suraAudioUrls(
            reciterId: id,
            sura: job.sura,
          )) {
            Success(:final value) => value,
            // Asked for verse by verse instead.
            Err() => const <VerseRef, Uri>{},
          }
        : const <VerseRef, Uri>{};

    DownloadStatus? stopped;
    var next = 0;
    Future<void> lane() async {
      while (next < verses.length && stopped == null && !stale()) {
        final verse = verses[next++];
        try {
          if (!await _mayDownload()) {
            stopped ??= DownloadStatus.waitingForWifi;
            return;
          }
          final url =
              known[verse] ??
              switch (await repository.recitationAudioUrl(
                reciterId: id,
                verse: verse,
              )) {
                Success(:final value) => value,
                Err(:final failure) => throw failure,
              };
          if (stale()) return;
          await library.keep(id, verse, url);
          refresh();
        } on RecitationStorageException {
          stopped ??= DownloadStatus.storageFull;
        } on Failure catch (failure) {
          // The source has no recording of this verse; the rest go on.
          if (failure.kind == FailureKind.notFound) continue;
          stopped ??= DownloadStatus.waitingForConnection;
        }
      }
    }

    await Future.wait([for (var i = 0; i < _lanes; i++) lane()]);
    return stopped;
  }

  Future<bool> _mayDownload() async =>
      state.mobileData || await metered() != true;

  /// Once a week, what is kept is compared with the source, as its terms ask: a reciter it no longer
  /// has is removed, and a recording it replaced is downloaded again.
  Future<void> _checkKept() async {
    final last = store.checkedAt;
    if (library.kept.isEmpty ||
        last != null && now().difference(last) < _checkEvery ||
        await metered() == true) {
      return;
    }
    final reciters = await repository.reciters();
    if (isClosed || reciters is! Success<List<Reciter>>) return;
    final ids = {for (final reciter in reciters.value) reciter.id};
    if (ids.isEmpty) return;
    for (final MapEntry(key: id, value: kept) in library.kept.entries) {
      // The list of the ones recorded by sura may be out of reach on its own.
      if (!ids.contains(id) && !SuraRecitations.has(id)) {
        await remove(id);
        continue;
      }
      for (final sura in kept.verses.keys.toList()) {
        final result = await repository.suraAudioUrls(
          reciterId: id,
          sura: sura,
        );
        if (isClosed) return;
        // Not now; asked again the next time the app opens.
        if (result is! Success<Map<VerseRef, Uri>>) return;
        final whole = state.isWhole(id, sura);
        var changed = false;
        for (var v = 1; v <= RecitationSizes.versesBy(id, sura); v++) {
          final verse = VerseRef(sura, v);
          final url = result.value[verse];
          if (library.find(id, verse) == null ||
              result.value.isEmpty ||
              url != null && library.isFrom(id, verse, url)) {
            continue;
          }
          await library.removeVerse(id, verse);
          changed = true;
        }
        if (changed) {
          refresh();
          if (whole) downloadSura(id, sura);
        }
      }
    }
    await store.setCheckedAt(now());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
