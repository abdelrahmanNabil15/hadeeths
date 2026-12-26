import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Storage of the make-up fasts counter.
abstract interface class QadaRepository {
  /// Null when the user has never entered anything.
  Future<QadaSnapshot?> load();

  /// Sets how many days the user had to make up in all (0 to [QadaSnapshot.maxTotal]), keeping
  /// the make-up fasts already logged. A total below what is logged leaves nothing owed.
  Future<void> setTotal(int total);

  /// Logs a make-up fast on [day]. False (and nothing changes) when nothing is owed or one is
  /// already logged for that day.
  Future<bool> markFasted(DayKey day);

  /// Takes back the latest logged day and returns it; null when there is none.
  Future<DayKey?> undoLast();
}
