import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

void main() {
  late UserDatabase database;
  late SqliteBagRepository repository;
  final today = DayKey(2026, 12, 21);

  setUp(() {
    database = UserDatabase.inMemory();
    repository = SqliteBagRepository(
      database.db,
      clock: FakeClock(DateTime.utc(2026, 12, 21, 12)),
    );
  });
  tearDown(() => database.close());

  void prayers(DayKey day, int count) {
    const names = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (var i = 0; i < count; i++) {
      database.db.execute(
        'INSERT INTO prayer_log (day, prayer) VALUES (?, ?)',
        [day.id, names[i]],
      );
    }
  }

  test('starts empty: no plan, nothing filled', () async {
    final s = await repository.load(today);
    expect(s.hasPlan, isFalse);
    expect(s.enabled, isEmpty);
    expect(s.streak, 0);
    expect(s.progress, 0);
    expect(s.week, hasLength(7));
    expect(s.week.last.day, today);
  });

  group('setHabits', () {
    test('stores the chosen habits in a fixed order', () async {
      await repository.setHabits({BagHabit.adhkar, BagHabit.wird});
      final s = await repository.load(today);
      expect(s.enabled, [BagHabit.wird, BagHabit.adhkar]);
      expect(s.hasPlan, isTrue);
      expect(s.capacity, 2 * BagSnapshot.daysToFill);
    });

    test('needs at least one habit, and all three are allowed', () async {
      expect(() => repository.setHabits({}), throwsRangeError);
      await repository.setHabits(BagHabit.values.toSet());
      expect((await repository.load(today)).enabled, hasLength(3));
    });

    test('changing the choice keeps what was ticked', () async {
      await repository.setHabits({BagHabit.wird, BagHabit.adhkar});
      await repository.toggle(today, BagHabit.wird);
      await repository.setHabits({BagHabit.adhkar});
      var s = await repository.load(today);
      expect(s.doneToday, isEmpty);
      await repository.setHabits({BagHabit.wird});
      s = await repository.load(today);
      expect(s.doneToday, {BagHabit.wird});
    });
  });

  group('toggle', () {
    test('ticks and unticks a habit in the bag', () async {
      await repository.setHabits({BagHabit.wird});
      expect(await repository.toggle(today, BagHabit.wird), isTrue);
      expect((await repository.load(today)).doneToday, {BagHabit.wird});
      expect(await repository.toggle(today, BagHabit.wird), isFalse);
      expect((await repository.load(today)).doneToday, isEmpty);
    });

    test('ignores a habit that is not in the bag', () async {
      await repository.setHabits({BagHabit.wird});
      expect(await repository.toggle(today, BagHabit.adhkar), isFalse);
      expect(
        database.db.select('SELECT * FROM bag_log'),
        isEmpty,
        reason: 'nothing written',
      );
    });

    test('the prayer habit cannot be ticked by hand', () async {
      await repository.setHabits({BagHabit.prayerOnTime});
      expect(await repository.toggle(today, BagHabit.prayerOnTime), isFalse);
      expect(database.db.select('SELECT * FROM bag_log'), isEmpty);
    });
  });

  group('prayer habit follows the prayer log', () {
    test('done only when all five are marked', () async {
      await repository.setHabits({BagHabit.prayerOnTime});
      prayers(today, 4);
      var s = await repository.load(today);
      expect(s.doneToday, isEmpty);
      expect(s.prayersToday, 4);
      database.db.execute(
        "INSERT INTO prayer_log (day, prayer) VALUES (?, 'isha')",
        [today.id],
      );
      s = await repository.load(today);
      expect(s.doneToday, {BagHabit.prayerOnTime});
      expect(s.prayersToday, 5);
      expect(s.streak, 1);
    });

    test('earlier full days count without opening the bag', () async {
      await repository.setHabits({BagHabit.prayerOnTime});
      prayers(today.addDays(-1), 5);
      prayers(today.addDays(-2), 5);
      final s = await repository.load(today);
      expect(s.streak, 2);
      expect(s.filled, 2);
    });

    test('a prayer log is ignored when the habit is not in the bag', () async {
      await repository.setHabits({BagHabit.wird});
      prayers(today, 5);
      final s = await repository.load(today);
      expect(s.doneToday, isEmpty);
      expect(s.streak, 0);
    });
  });

  group('streak', () {
    Future<void> tick(int daysAgo) async =>
        repository.toggle(today.addDays(-daysAgo), BagHabit.wird);

    test('counts consecutive days ending today', () async {
      await repository.setHabits({BagHabit.wird});
      for (final d in [0, 1, 2]) {
        await tick(d);
      }
      expect((await repository.load(today)).streak, 3);
    });

    test(
      'an empty today does not break it: it counts from yesterday',
      () async {
        await repository.setHabits({BagHabit.wird});
        for (final d in [1, 2]) {
          await tick(d);
        }
        expect((await repository.load(today)).streak, 2);
      },
    );

    test('a gap ends it', () async {
      await repository.setHabits({BagHabit.wird});
      for (final d in [0, 1, 3, 4]) {
        await tick(d);
      }
      expect((await repository.load(today)).streak, 2);
    });

    test('two days without anything and it starts again from zero', () async {
      await repository.setHabits({BagHabit.wird});
      await tick(3);
      expect((await repository.load(today)).streak, 0);
    });

    test('the week strip marks the days that had something', () async {
      await repository.setHabits({BagHabit.wird});
      await tick(0);
      await tick(2);
      final s = await repository.load(today);
      expect(
        [for (final d in s.week) d.done],
        [false, false, false, false, true, false, true],
      );
    });
  });

  group('filling', () {
    test('progress is habit-days over a month, never above one', () async {
      await repository.setHabits({BagHabit.wird});
      for (var i = 0; i < 15; i++) {
        await repository.toggle(today.addDays(-i), BagHabit.wird);
      }
      expect((await repository.load(today)).progress, 0.5);
      for (var i = 15; i < 40; i++) {
        await repository.toggle(today.addDays(-i), BagHabit.wird);
      }
      expect((await repository.load(today)).progress, 1.0);
    });
  });
}
