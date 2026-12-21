import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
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
}
