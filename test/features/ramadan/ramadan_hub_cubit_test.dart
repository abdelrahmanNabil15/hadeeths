import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

class _Failing implements BagRepository {
  @override
  Future<BagSnapshot> load(DayKey today) async => throw StateError('db');
  @override
  Future<void> setHabits(Set<BagHabit> habits) async {}
  @override
  Future<bool> toggle(DayKey day, BagHabit habit) async => false;
}

void main() {
  late UserDatabase database;
  late FakeClock clock;

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2027, 1, 20, 12));
  });
  tearDown(() => database.close());

  RamadanHubCubit cubit({
    BagRepository? bag,
    bool withQada = true,
    int? days = 19,
  }) => RamadanHubCubit(
    clock: clock,
    bag: bag ?? SqliteBagRepository(database.db, clock: clock),
    qada: withQada ? SqliteQadaRepository(database.db, clock: clock) : null,
    facts: (_) async => (daysToRamadan: days, inRamadan: false),
  );

  test('starts without a snapshot, then reads each item', () async {
    final c = cubit();
    expect(c.state, isNull);
    await c.load();
    expect(c.state!.bag!.hasPlan, isFalse);
    expect(c.state!.qada, isNull);
    expect(c.state!.daysToRamadan, 19);
    await c.close();
  });

  test(
    'the Home card shows before Ramadan while the bag is not started',
    () async {
      final c = cubit();
      await c.load();
      expect(c.state!.showHomeCard, isTrue);
      await SqliteBagRepository(
        database.db,
        clock: clock,
      ).setHabits({BagHabit.wird});
      await c.load();
      expect(c.state!.showHomeCard, isFalse);
      await c.close();
    },
  );

  test('no Home card too early or without a count', () async {
    final before = cubit(days: RamadanHubSnapshot.leadDays + 1);
    await before.load();
    expect(before.state!.showHomeCard, isFalse);
    final first = cubit(days: RamadanHubSnapshot.leadDays);
    await first.load();
    expect(first.state!.showHomeCard, isTrue);
    final noDays = cubit(days: null);
    await noDays.load();
    expect(noDays.state!.showHomeCard, isFalse);
    await before.close();
    await first.close();
    await noDays.close();
  });

  test('qada status comes from its own counter', () async {
    await SqliteQadaRepository(database.db, clock: clock).setTotal(9);
    final c = cubit();
    await c.load();
    expect(c.state!.qada!.total, 9);
    await c.close();
  });

  test('a part that cannot be read is left out, not an error', () async {
    final c = cubit(bag: _Failing());
    await c.load();
    expect(c.state, isNotNull);
    expect(c.state!.bag, isNull);
    expect(c.state!.showHomeCard, isFalse);
    await c.close();
  });

  test('facts that fail leave the count empty', () async {
    final c = RamadanHubCubit(
      clock: clock,
      facts: (_) async => throw StateError('calendar'),
    );
    await c.load();
    expect(c.state!.daysToRamadan, isNull);
    expect(c.state!.preparing, isFalse);
    await c.close();
  });
}
