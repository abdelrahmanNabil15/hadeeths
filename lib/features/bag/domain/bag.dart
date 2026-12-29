import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// The things a user can put in the Ramadan bag. At most [BagSnapshot.maxHabits] at once.
enum BagHabit {
  /// A daily portion of the Quran, ticked by hand.
  wird('wird'),

  /// Every prayer of the day marked as prayed: follows the prayer log, never ticked by hand.
  prayerOnTime('prayer_on_time'),

  /// The morning and evening adhkar, ticked by hand.
  adhkar('adhkar');

  const BagHabit(this.id);

  /// The value stored in the database.
  final String id;

  /// Whether the user ticks this one themselves.
  bool get tickedByHand => this != prayerOnTime;

  static BagHabit? fromId(String id) {
    for (final habit in values) {
      if (habit.id == id) return habit;
    }
    return null;
  }
}

/// One day of the week strip: whether anything in the bag was done that day.
class BagDay extends Equatable {
  const BagDay(this.day, {required this.done});

  final DayKey day;
  final bool done;

  @override
  List<Object?> get props => [day, done];
}

/// Everything the bag screen shows for one day.
class BagSnapshot extends Equatable {
  const BagSnapshot({
    required this.enabled,
    required this.doneToday,
    required this.week,
    required this.streak,
    required this.filled,
    required this.capacity,
    required this.prayersToday,
  });

  static const maxHabits = 3;
  static const prayersPerDay = 5;

  /// The habits in the bag, in the order of [BagHabit].
  final List<BagHabit> enabled;

  /// The habits done today (among [enabled]).
  final Set<BagHabit> doneToday;

  /// The last seven days, oldest first, the last one being today.
  final List<BagDay> week;

  /// Days in a row, up to today, on which at least one habit was done. A day that has not
  /// happened yet never breaks it: if today is still empty it counts from yesterday.
  final int streak;

  /// Habit-days done so far.
  final int filled;

  /// Habit-days there would be if every habit were done on every day of a month.
  final int capacity;

  /// How many prayers are marked as prayed today.
  final int prayersToday;

  bool get hasPlan => enabled.isNotEmpty;

  /// How full the bag is, from 0 to 1.
  double get progress =>
      capacity == 0 ? 0 : (filled / capacity).clamp(0.0, 1.0);

  /// Days a month fills the bag over.
  static const daysToFill = 30;

  @override
  List<Object?> get props => [
    enabled,
    doneToday,
    week,
    streak,
    filled,
    capacity,
    prayersToday,
  ];
}
