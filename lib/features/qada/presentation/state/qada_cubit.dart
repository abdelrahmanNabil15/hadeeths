import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Days until the next 1 Ramadan from [today], or null when it cannot be told.
typedef NextRamadanDays = Future<int?> Function(DateTime today);

enum QadaStatus { loading, ready, unavailable }

class QadaState extends Equatable {
  const QadaState({
    this.status = QadaStatus.loading,
    this.snapshot,
    this.today,
    this.daysToRamadan,
    this.saveFailed = false,
  });

  final QadaStatus status;

  /// Null until the user has entered a number.
  final QadaSnapshot? snapshot;

  final DayKey? today;

  /// Whole days until the next Ramadan; null when unknown.
  final int? daysToRamadan;

  /// The last change could not be saved (nothing was changed on screen either).
  final bool saveFailed;

  /// A make-up fast is already logged for today.
  bool get doneToday => snapshot?.recent.firstOrNull == today && today != null;

  QadaState copyWith({
    QadaStatus? status,
    QadaSnapshot? Function()? snapshot,
    DayKey? today,
    int? Function()? daysToRamadan,
    bool? saveFailed,
  }) => QadaState(
    status: status ?? this.status,
    snapshot: snapshot == null ? this.snapshot : snapshot(),
    today: today ?? this.today,
    daysToRamadan: daysToRamadan == null ? this.daysToRamadan : daysToRamadan(),
    saveFailed: saveFailed ?? this.saveFailed,
  );

  @override
  List<Object?> get props => [
    status,
    snapshot,
    today,
    daysToRamadan,
    saveFailed,
  ];
}

/// The make-up fasts screen's logic. Every change is written first and the screen shows what was
/// stored, so what is shown is never ahead of the database.
class QadaCubit extends Cubit<QadaState> {
  QadaCubit({
    required this.repository,
    required this.clock,
    this.nextRamadanDays,
  }) : super(const QadaState());

  final QadaRepository repository;
  final Clock clock;
  final NextRamadanDays? nextRamadanDays;

  /// The calendar day on the phone's own clock.
  DayKey _today() => DayKey.fromWallClock(clock.now().toLocal());

  Future<void> load() async {
    final today = _today();
    try {
      final snapshot = await repository.load();
      final days = await nextRamadanDays?.call(
        DateTime(today.year, today.month, today.day),
      );
      if (isClosed) return;
      emit(
        QadaState(
          status: QadaStatus.ready,
          snapshot: snapshot,
          today: today,
          daysToRamadan: days,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(status: QadaStatus.unavailable, today: today));
    }
  }

  /// Sets how many days were owed in all (see [QadaRepository.setTotal]).
  Future<void> setTotal(int total) => _change(() => repository.setTotal(total));

  /// One make-up fast logged for today.
  Future<void> markToday() async {
    final today = _today();
    await _change(() => repository.markFasted(today), today: today);
  }

  /// Takes back the latest logged day.
  Future<void> undo() => _change(repository.undoLast);

  Future<void> _change(
    Future<Object?> Function() write, {
    DayKey? today,
  }) async {
    try {
      await write();
      final snapshot = await repository.load();
      if (isClosed) return;
      emit(
        state.copyWith(
          snapshot: () => snapshot,
          today: today ?? _today(),
          saveFailed: false,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(saveFailed: true));
    }
  }
}
