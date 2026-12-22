import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// The days of Ramadan that are left or coming, first and last; null when it cannot be told.
typedef KhatmaSeason = ({DayKey start, DayKey end});
typedef KhatmaSeasonOf = Future<KhatmaSeason?> Function(DayKey today);

/// The page the user last read in the mushaf, or null.
typedef LastReadPage = Future<int?> Function();

/// How long a page stays in front of the reader before it counts as read.
const khatmaPageDwell = Duration(seconds: 8);

/// A page that was open this long counts as soon as the reader turns to the next one.
const khatmaPageGlance = Duration(seconds: 2);

enum KhatmaStatus { loading, ready, unavailable }

/// Something to tell the user once.
enum KhatmaNotice { saveFailed, tooMany }

class KhatmaState extends Equatable {
  const KhatmaState({
    this.status = KhatmaStatus.loading,
    this.khatmas = const [],
    this.today,
    this.season,
    this.lastPage,
    this.notice,
  });

  final KhatmaStatus status;
  final List<Khatma> khatmas;
  final DayKey? today;
  final KhatmaSeason? season;
  final int? lastPage;
  final KhatmaNotice? notice;

  Khatma? get active => khatmas.where((k) => k.isActive).firstOrNull;

  Khatma? byId(String id) => khatmas.where((k) => k.id == id).firstOrNull;

  List<Khatma> get open => [
    for (final k in khatmas)
      if (!k.isComplete) k,
  ];

  List<Khatma> get completed => [
    for (final k in khatmas)
      if (k.isComplete) k,
  ];

  KhatmaState _with({KhatmaStatus? status, KhatmaNotice? notice}) =>
      KhatmaState(
        status: status ?? this.status,
        khatmas: khatmas,
        today: today,
        season: season,
        lastPage: lastPage,
        notice: notice,
      );

  @override
  List<Object?> get props => [status, khatmas, today, season, lastPage, notice];
}

/// The khatmas' logic. Every change is written first and the screen then shows what was stored.
class KhatmaCubit extends Cubit<KhatmaState> {
  KhatmaCubit({
    required this.repository,
    required this.clock,
    this.seasonOf,
    this.lastReadPage,
  }) : super(const KhatmaState());

  final KhatmaRepository repository;
  final Clock clock;
  final KhatmaSeasonOf? seasonOf;
  final LastReadPage? lastReadPage;

  DayKey _today() => DayKey.fromWallClock(clock.now().toLocal());

  Future<void> load() async {
    final today = _today();
    try {
      final khatmas = await repository.load();
      final season = await _optional(() async => seasonOf?.call(today));
      final page = await _optional(() async => lastReadPage?.call());
      if (isClosed) return;
      emit(
        KhatmaState(
          status: KhatmaStatus.ready,
          khatmas: khatmas,
          today: today,
          season: season,
          lastPage: page,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state._with(status: KhatmaStatus.unavailable));
    }
  }

  static Future<T?> _optional<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on Object {
      return null;
    }
  }

  /// Each returns whether the change was stored.
  Future<bool> create(List<KhatmaDraft> drafts) =>
      _write(() => repository.create(drafts, _today()));

  Future<bool> activate(String id) => _write(() => repository.activate(id));

  Future<bool> rename(String id, String name) =>
      _write(() => repository.rename(id, name));

  Future<bool> reschedule(String id, DayKey end) =>
      _write(() => repository.reschedule(id, end, _today()));

  Future<bool> reached(String id, int page) =>
      _write(() => repository.reached(id, page, _today()));

  /// Records the pages from [from] to [to] as read today.
  Future<bool> readPages(String id, int from, int to) => _write(() async {
    final today = _today();
    for (var page = from; page <= to; page++) {
      await repository.markRead(id, page, today);
    }
  });

  Future<bool> delete(String id) => _write(() => repository.delete(id));

  Future<bool> _write(Future<void> Function() change) async {
    KhatmaNotice? notice;
    try {
      await change();
    } on TooManyKhatmas {
      notice = KhatmaNotice.tooMany;
    } on Object {
      notice = KhatmaNotice.saveFailed;
    }
    if (isClosed) return notice == null;
    if (notice != null) {
      emit(state._with(notice: notice));
      emit(state._with());
      return false;
    }
    await load();
    return true;
  }
}
