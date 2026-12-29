import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Storage of the Ramadan bag.
abstract interface class BagRepository {
  /// Everything for [today]. [BagSnapshot.hasPlan] is false until the user picked habits.
  Future<BagSnapshot> load(DayKey today);

  /// Puts exactly [habits] in the bag (one to [BagSnapshot.maxHabits]), keeping what was ticked.
  Future<void> setHabits(Set<BagHabit> habits);

  /// Ticks or unticks [habit] on [day]. Returns whether it is ticked afterwards. Does nothing
  /// (and returns the current state) for a habit that is not in the bag or that follows the
  /// prayer log.
  Future<bool> toggle(DayKey day, BagHabit habit);
}
