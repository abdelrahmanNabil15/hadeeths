import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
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
    this.reminderOn = false,
    this.reminderProblem,
  });

  final QadaStatus status;

  /// Null until the user has entered a number.
  final QadaSnapshot? snapshot;

  final DayKey? today;

  /// Whole days until the next Ramadan; null when unknown.
  final int? daysToRamadan;

  /// The last change could not be saved (nothing was changed on screen either).
  final bool saveFailed;

  /// The weekly reminder is on.
  final bool reminderOn;

  /// Why the reminder could not be switched on, when it could not.
  final QadaReminderOutcome? reminderProblem;

  /// A make-up fast is already logged for today.
  bool get doneToday => snapshot?.recent.firstOrNull == today && today != null;

  QadaState copyWith({
    QadaStatus? status,
    QadaSnapshot? Function()? snapshot,
    DayKey? today,
    int? Function()? daysToRamadan,
    bool? saveFailed,
    bool? reminderOn,
    QadaReminderOutcome? Function()? reminderProblem,
  }) => QadaState(
    status: status ?? this.status,
    snapshot: snapshot == null ? this.snapshot : snapshot(),
    today: today ?? this.today,
    daysToRamadan: daysToRamadan == null ? this.daysToRamadan : daysToRamadan(),
    saveFailed: saveFailed ?? this.saveFailed,
    reminderOn: reminderOn ?? this.reminderOn,
    reminderProblem: reminderProblem == null
        ? this.reminderProblem
        : reminderProblem(),
  );

  @override
  List<Object?> get props => [
    status,
    snapshot,
    today,
    daysToRamadan,
    saveFailed,
    reminderOn,
    reminderProblem,
  ];
}

/// The make-up fasts screen's logic. Every change is written first and the screen shows what was
/// stored, so what is shown is never ahead of the database.
class QadaCubit extends Cubit<QadaState> {
  QadaCubit({
    required this.repository,
    required this.clock,
    this.nextRamadanDays,
    this.reminders,
  }) : super(const QadaState());

  final QadaRepository repository;
  final Clock clock;
  final NextRamadanDays? nextRamadanDays;

  /// The weekly reminder; null when it is not offered.
  final QadaReminders? reminders;

  /// The calendar day on the phone's own clock.
  DayKey _today() => DayKey.fromWallClock(clock.now().toLocal());

  Future<void> load() async {
    final today = _today();
    try {
      final snapshot = await repository.load();
      final days = await nextRamadanDays?.call(
        DateTime(today.year, today.month, today.day),
      );
      final reminderOn = await _reminderOn();
      if (isClosed) return;
      emit(
        QadaState(
          status: QadaStatus.ready,
          snapshot: snapshot,
          today: today,
          daysToRamadan: days,
          reminderOn: reminderOn,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(status: QadaStatus.unavailable, today: today));
    }
  }

  Future<bool> _reminderOn() async {
    try {
      return await reminders?.isOn() ?? false;
    } on Object {
      return false;
    }
  }

  /// Switches the weekly reminder on or off. The explanation is shown by [explain] before the
  /// system asks for the notification permission; if it is not given the reminder stays off and
  /// the reason is in [QadaState.reminderProblem].
  Future<void> setReminder(
    bool on, {
    required Future<bool> Function() explain,
  }) async {
    final reminders = this.reminders;
    if (reminders == null) return;
    try {
      final outcome = await reminders.setOn(on, explain: explain);
      if (isClosed) return;
      emit(
        state.copyWith(
          reminderOn: outcome == QadaReminderOutcome.done
              ? on
              : state.reminderOn,
          reminderProblem: () =>
              outcome == QadaReminderOutcome.done ? null : outcome,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(reminderProblem: () => QadaReminderOutcome.unavailable),
      );
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await reminders?.openSettings();
    } on Object {
      // Nothing more can be done from here.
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
      // A reminder is only sent while something is owed.
      if (state.reminderOn) await reminders?.refresh();
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(saveFailed: true));
    }
  }
}
