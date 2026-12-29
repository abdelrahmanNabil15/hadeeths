import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:sqlite3/sqlite3.dart';

/// The bag in the user's own database (tables `bag_habit` and `bag_log`, and the prayer log).
class SqliteBagRepository implements BagRepository {
  SqliteBagRepository(this._db, {this.clock = const SystemClock()});

  final Database _db;
  final Clock clock;

  /// How far back the streak is counted.
  static const streakLookback = 400;

  @override
  Future<BagSnapshot> load(DayKey today) async {
    final enabled = _enabled();
    final prayer = enabled.contains(BagHabit.prayerOnTime);
    final byHand = [
      for (final habit in enabled)
        if (habit.tickedByHand) habit.id,
    ];
    final from = today.addDays(-streakLookback).id;

    // Days with at least one habit done.
    final active = <String>{};
    var filled = 0;
    if (byHand.isNotEmpty) {
      final marks = _marks(byHand);
      final rows = _db.select(
        'SELECT day FROM bag_log WHERE habit IN ($marks) AND day >= ?',
        [...byHand, from],
      );
      for (final r in rows) {
        active.add(r['day'] as String);
      }
      filled +=
          _db
                  .select(
                    'SELECT COUNT(*) AS n FROM bag_log WHERE habit IN ($marks)',
                    byHand,
                  )
                  .first['n']
              as int;
    }
    final prayerDays = prayer ? _prayerDays() : const <String>{};
    filled += prayerDays.length;
    active.addAll(prayerDays.where((d) => d.compareTo(from) >= 0));

    final doneToday = <BagHabit>{
      if (byHand.isNotEmpty)
        for (final r in _db.select(
          'SELECT habit FROM bag_log WHERE day = ? '
          'AND habit IN (${_marks(byHand)})',
          [today.id, ...byHand],
        ))
          ?BagHabit.fromId(r['habit'] as String),
      if (prayerDays.contains(today.id)) BagHabit.prayerOnTime,
    };

    final week = [
      for (var i = 6; i >= 0; i--)
        BagDay(today.addDays(-i), done: active.contains(today.addDays(-i).id)),
    ];
    var streak = 0;
    var day = active.contains(today.id) ? today : today.addDays(-1);
    while (active.contains(day.id)) {
      streak++;
      day = day.addDays(-1);
    }
    return BagSnapshot(
      enabled: enabled,
      doneToday: doneToday,
      week: week,
      streak: streak,
      filled: filled,
      capacity: enabled.length * BagSnapshot.daysToFill,
      prayersToday:
          _db.select('SELECT COUNT(*) AS n FROM prayer_log WHERE day = ?', [
                today.id,
              ]).first['n']
              as int,
    );
  }

  @override
  Future<void> setHabits(Set<BagHabit> habits) async {
    if (habits.isEmpty || habits.length > BagSnapshot.maxHabits) {
      throw RangeError.range(habits.length, 1, BagSnapshot.maxHabits, 'habits');
    }
    _db.execute('BEGIN');
    try {
      final now = clock.now().millisecondsSinceEpoch;
      for (final habit in BagHabit.values) {
        _db.execute(
          'INSERT INTO bag_habit (habit, enabled, updated_at) VALUES (?, ?, ?) '
          'ON CONFLICT(habit) DO UPDATE SET enabled = excluded.enabled, '
          'updated_at = excluded.updated_at',
          [habit.id, habits.contains(habit) ? 1 : 0, now],
        );
      }
      _db.execute('COMMIT');
    } on Object {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  @override
  Future<bool> toggle(DayKey day, BagHabit habit) async {
    final inBag = _enabled().contains(habit);
    if (!inBag || !habit.tickedByHand) {
      return _isDone(day, habit);
    }
    final done = _isDone(day, habit);
    if (done) {
      _db.execute('DELETE FROM bag_log WHERE day = ? AND habit = ?', [
        day.id,
        habit.id,
      ]);
    } else {
      _db.execute('INSERT INTO bag_log (day, habit) VALUES (?, ?)', [
        day.id,
        habit.id,
      ]);
    }
    return !done;
  }

  bool _isDone(DayKey day, BagHabit habit) {
    if (habit == BagHabit.prayerOnTime) return _prayerDays().contains(day.id);
    return _db.select('SELECT 1 FROM bag_log WHERE day = ? AND habit = ?', [
      day.id,
      habit.id,
    ]).isNotEmpty;
  }

  List<BagHabit> _enabled() {
    final rows = _db.select('SELECT habit FROM bag_habit WHERE enabled = 1');
    final habits = {
      for (final r in rows) ?BagHabit.fromId(r['habit'] as String),
    };
    return [
      for (final habit in BagHabit.values)
        if (habits.contains(habit)) habit,
    ];
  }

  /// Days on which every prayer of the day is marked as prayed.
  Set<String> _prayerDays() => {
    for (final r in _db.select(
      'SELECT day FROM prayer_log GROUP BY day HAVING COUNT(*) = ?',
      [BagSnapshot.prayersPerDay],
    ))
      r['day'] as String,
  };

  static String _marks(List<Object?> values) =>
      List.filled(values.length, '?').join(', ');
}
