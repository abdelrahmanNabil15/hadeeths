import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// What the user owes and has made up so far.
class QadaSnapshot extends Equatable {
  const QadaSnapshot({
    required this.owed,
    required this.done,
    this.recent = const [],
  });

  /// The largest number of days that can be entered.
  static const maxTotal = 999;

  /// Days still owed.
  final int owed;

  /// Make-up fasts logged so far.
  final int done;

  /// The days a make-up fast was logged, latest first (a short list, not the whole history).
  final List<DayKey> recent;

  /// Days owed when the user entered them: what is left plus what was made up.
  int get total => owed + done;

  /// True when there is something to make up or something made up.
  bool get hasPlan => total > 0;

  bool get finished => hasPlan && owed == 0;

  @override
  List<Object?> get props => [owed, done, recent];
}
