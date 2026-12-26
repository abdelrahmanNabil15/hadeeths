import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Days until the next 1 Ramadan from a date, or null when it cannot be told.
typedef BagDaysToRamadan = Future<int?> Function(DateTime today);

enum BagStatus { loading, ready, unavailable }

class BagState extends Equatable {
  const BagState({
    this.status = BagStatus.loading,
    this.snapshot,
    this.today,
    this.daysToRamadan,
    this.saveFailed = false,
  });

  final BagStatus status;
  final BagSnapshot? snapshot;
  final DayKey? today;
  final int? daysToRamadan;

  /// The last change could not be written; the screen shows what is stored.
  final bool saveFailed;

  BagState copyWith({
    BagStatus? status,
    BagSnapshot? snapshot,
    DayKey? today,
    int? Function()? daysToRamadan,
    bool? saveFailed,
  }) => BagState(
    status: status ?? this.status,
    snapshot: snapshot ?? this.snapshot,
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

/// The Ramadan bag's logic. Every change is written first and the screen then shows what was
/// stored, so it is never ahead of the database.
class BagCubit extends Cubit<BagState> {
  BagCubit({required this.repository, required this.clock, this.daysToRamadan})
    : super(const BagState());

  final BagRepository repository;
  final Clock clock;
  final BagDaysToRamadan? daysToRamadan;

  /// The calendar day on the phone's own clock.
  DayKey _today() => DayKey.fromWallClock(clock.now().toLocal());

  Future<void> load() async {
    final today = _today();
    try {
      final snapshot = await repository.load(today);
      final days = await _days(today);
      if (isClosed) return;
      emit(
        BagState(
          status: BagStatus.ready,
          snapshot: snapshot,
          today: today,
          daysToRamadan: days,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(status: BagStatus.unavailable, today: today));
    }
  }

  Future<int?> _days(DayKey today) async {
    try {
      return await daysToRamadan?.call(
        DateTime(today.year, today.month, today.day),
      );
    } on Object {
      return null;
    }
  }

  /// Puts [habits] in the bag (one to three).
  Future<void> chooseHabits(Set<BagHabit> habits) =>
      _write(() => repository.setHabits(habits));

  /// Ticks or unticks [habit] for today.
  Future<void> toggle(BagHabit habit) {
    final today = state.today ?? _today();
    return _write(() => repository.toggle(today, habit));
  }

  Future<void> _write(Future<void> Function() change) async {
    try {
      await change();
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(saveFailed: true));
      emit(state.copyWith(saveFailed: false));
      return;
    }
    await load();
  }
}
