import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Thrown by [KhatmaRepository.create] when it would pass [Khatma.maxOpen].
class TooManyKhatmas implements Exception {
  const TooManyKhatmas();
}

/// Storage of the khatmas. At most one is active at a time.
abstract interface class KhatmaRepository {
  /// Every khatma: the active one first, then the others under way, then the completed ones.
  Future<List<Khatma>> load();

  /// Starts [drafts] together (all or none). The first becomes the active one when nothing else
  /// is, or when its first day has come.
  Future<void> create(List<KhatmaDraft> drafts, DayKey today);

  Future<void> activate(String id);

  /// A blank [name] goes back to the default one.
  Future<void> rename(String id, String? name);

  /// Moves the last day, and records that missed days were dealt with on [today].
  Future<void> reschedule(String id, DayKey endDay, DayKey today);

  /// Records [page] as read on [today]; a page already read keeps its day.
  Future<void> markRead(String id, int page, DayKey today);

  /// The user is at [page]: every page up to it is read, and none after it.
  Future<void> reached(String id, int page, DayKey today);

  Future<void> delete(String id);
}
