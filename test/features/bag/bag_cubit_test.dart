import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/bag/presentation/state/bag_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

class _Failing implements BagRepository {
  @override
  Future<BagSnapshot> load(DayKey today) async => throw StateError('db');

  @override
  Future<void> setHabits(Set<BagHabit> habits) async => throw StateError('db');

  @override
  Future<bool> toggle(DayKey day, BagHabit habit) async =>
      throw StateError('db');
}

class _WritesFail extends SqliteBagRepository {
  _WritesFail(super.db);

  @override
  Future<bool> toggle(DayKey day, BagHabit habit) async =>
      throw StateError('disk full');
}

void main() {
  late UserDatabase database;
  late FakeClock clock;
  late SqliteBagRepository repository;

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2026, 12, 21, 12));
    repository = SqliteBagRepository(database.db, clock: clock);
  });
  tearDown(() => database.close());

  BagCubit cubit({BagRepository? repo}) => BagCubit(
    repository: repo ?? repository,
    clock: clock,
    daysToRamadan: (_) async => 49,
  );

  test('loads an empty bag with the days to Ramadan', () async {
    final c = cubit();
    await c.load();
    expect(c.state.status, BagStatus.ready);
    expect(c.state.snapshot!.hasPlan, isFalse);
    expect(c.state.daysToRamadan, 49);
    expect(c.state.today, DayKey(2026, 12, 21));
    await c.close();
  });

  test('choosing habits then ticking one updates what is shown', () async {
    final c = cubit();
    await c.load();
    await c.chooseHabits({BagHabit.wird, BagHabit.adhkar});
    expect(c.state.snapshot!.enabled, [BagHabit.wird, BagHabit.adhkar]);
    await c.toggle(BagHabit.wird);
    expect(c.state.snapshot!.doneToday, {BagHabit.wird});
    expect(c.state.snapshot!.streak, 1);
    await c.toggle(BagHabit.wird);
    expect(c.state.snapshot!.doneToday, isEmpty);
    await c.close();
  });

  test(
    'uses the phone day: a late UTC clock is the next day in Cairo',
    () async {
      clock.set(DateTime.utc(2026, 12, 21, 23, 30));
      final c = cubit();
      await c.load();
      final expected = DayKey.fromWallClock(clock.now().toLocal());
      expect(c.state.today, expected);
      await c.close();
    },
  );

  test('a database that cannot be read is unavailable, not a crash', () async {
    final c = cubit(repo: _Failing());
    await c.load();
    expect(c.state.status, BagStatus.unavailable);
    await c.close();
  });

  test('a failed write flags it once and keeps what is stored', () async {
    final c = cubit(repo: _WritesFail(database.db));
    await c.load();
    await c.chooseHabits({BagHabit.wird});
    final seen = <bool>[];
    final sub = c.stream.listen((s) => seen.add(s.saveFailed));
    await c.toggle(BagHabit.wird);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(seen, contains(true));
    expect(c.state.saveFailed, isFalse);
    expect(c.state.snapshot!.doneToday, isEmpty);
    await c.close();
  });

  test('days to Ramadan that cannot be told stay null', () async {
    final c = BagCubit(
      repository: repository,
      clock: clock,
      daysToRamadan: (_) async => throw StateError('no calendar'),
    );
    await c.load();
    expect(c.state.status, BagStatus.ready);
    expect(c.state.daysToRamadan, isNull);
    await c.close();
  });
}
