import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

class _Failing implements QadaRepository {
  @override
  Future<QadaSnapshot?> load() async => throw StateError('db');
  @override
  Future<void> setTotal(int total) async => throw StateError('db');
  @override
  Future<bool> markFasted(DayKey day) async => throw StateError('db');
  @override
  Future<DayKey?> undoLast() async => throw StateError('db');
}

class FakeQadaReminders implements QadaReminders {
  bool on = false;
  int refreshes = 0;
  int settingsOpened = 0;
  QadaReminderOutcome next = QadaReminderOutcome.done;
  bool throws = false;

  @override
  Future<bool> isOn() async => on;

  @override
  Future<QadaReminderOutcome> setOn(
    bool value, {
    required Future<bool> Function() explain,
  }) async {
    if (throws) throw StateError('x');
    // The real service explains first, then asks the system.
    if (value && !await explain()) return QadaReminderOutcome.declined;
    if (next == QadaReminderOutcome.done) on = value;
    return next;
  }

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

void main() {
  late UserDatabase database;
  late FakeClock clock;
  late QadaCubit cubit;

  QadaCubit build({NextRamadanDays? days}) => QadaCubit(
    repository: SqliteQadaRepository(database.db, clock: clock),
    clock: clock,
    nextRamadanDays: days,
  );

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2026, 12, 21, 12));
    cubit = build(days: (_) async => 49);
  });
  tearDown(() async {
    await cubit.close();
    database.close();
  });

  test('starts empty and knows the days to Ramadan', () async {
    await cubit.load();
    expect(cubit.state.status, QadaStatus.ready);
    expect(cubit.state.snapshot, isNull);
    expect(cubit.state.daysToRamadan, 49);
  });

  test('setTotal then markToday updates what is shown', () async {
    await cubit.load();
    await cubit.setTotal(7);
    expect(cubit.state.snapshot!.owed, 7);
    await cubit.markToday();
    expect(cubit.state.snapshot!.owed, 6);
    expect(cubit.state.doneToday, isTrue);
  });

  test('marking twice on one day changes nothing the second time', () async {
    await cubit.load();
    await cubit.setTotal(3);
    await cubit.markToday();
    await cubit.markToday();
    expect(cubit.state.snapshot!.owed, 2);
  });

  test('undo takes the day back and today can be marked again', () async {
    await cubit.load();
    await cubit.setTotal(3);
    await cubit.markToday();
    await cubit.undo();
    expect(cubit.state.snapshot!.owed, 3);
    expect(cubit.state.doneToday, isFalse);
  });

  test('a new day allows another make-up fast', () async {
    await cubit.load();
    await cubit.setTotal(3);
    await cubit.markToday();
    clock.advance(const Duration(days: 1));
    await cubit.markToday();
    expect(cubit.state.snapshot!.owed, 1);
  });

  test('a failing store leaves the screen unavailable', () async {
    final failing = QadaCubit(repository: _Failing(), clock: clock);
    await failing.load();
    expect(failing.state.status, QadaStatus.unavailable);
    await failing.close();
  });

  test('a failed save is reported and nothing on screen changes', () async {
    final failing = QadaCubit(repository: _Failing(), clock: clock);
    await failing.setTotal(3);
    expect(failing.state.saveFailed, isTrue);
    expect(failing.state.snapshot, isNull);
    await failing.close();
  });

  group('the weekly reminder', () {
    late FakeQadaReminders reminders;
    QadaCubit withReminders() => QadaCubit(
      repository: SqliteQadaRepository(database.db, clock: clock),
      clock: clock,
      reminders: reminders,
    );

    setUp(() => reminders = FakeQadaReminders());

    test('is off to begin with and reads the saved choice', () async {
      reminders.on = true;
      final c = withReminders();
      await c.load();
      expect(c.state.reminderOn, isTrue);
      await c.close();
    });

    test('switching on and off follows the outcome', () async {
      final c = withReminders();
      await c.load();
      await c.setReminder(true, explain: () async => true);
      expect(c.state.reminderOn, isTrue);
      expect(c.state.reminderProblem, isNull);
      await c.setReminder(false, explain: () async => true);
      expect(c.state.reminderOn, isFalse);
      await c.close();
    });

    test('a refusal keeps it off and says why', () async {
      reminders.next = QadaReminderOutcome.needsSettings;
      final c = withReminders();
      await c.load();
      await c.setReminder(true, explain: () async => true);
      expect(c.state.reminderOn, isFalse);
      expect(c.state.reminderProblem, QadaReminderOutcome.needsSettings);
      await c.openNotificationSettings();
      expect(reminders.settingsOpened, 1);
      await c.close();
    });

    test('an error becomes "unavailable"', () async {
      reminders.throws = true;
      final c = withReminders();
      await c.load();
      await c.setReminder(true, explain: () async => true);
      expect(c.state.reminderProblem, QadaReminderOutcome.unavailable);
      await c.close();
    });

    test('plans again after a change, only while it is on', () async {
      final c = withReminders();
      await c.load();
      await c.setTotal(3);
      expect(reminders.refreshes, 0);
      await c.setReminder(true, explain: () async => true);
      await c.markToday();
      expect(reminders.refreshes, 1);
      await c.undo();
      expect(reminders.refreshes, 2);
      await c.close();
    });

    test('without a reminder service nothing happens', () async {
      await cubit.load();
      await cubit.setReminder(true, explain: () async => true);
      expect(cubit.state.reminderOn, isFalse);
    });
  });
}
