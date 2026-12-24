import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

enum RamadanPhase {
  /// From Fajr to Maghrib: the time left is to iftar.
  fasting,

  /// The minutes just after Maghrib.
  iftar,

  /// The night before a fast: the time left is to Fajr, the end of suhoor.
  night,
}

/// Where a moment falls in Ramadan: fasting, at iftar, or in a night that a fast follows.
class RamadanMoment extends Equatable {
  const RamadanMoment({
    required this.phase,
    required this.fast,
    required this.until,
  });

  /// How long after Maghrib it is time for iftar, before counting to the end of suhoor.
  static const iftarMinutes = 25;

  final RamadanPhase phase;

  /// The day of Ramadan being fasted; at night, the one that is coming.
  final int fast;

  /// When this phase ends: Maghrib, the end of the iftar minutes, or Fajr.
  final DateTime until;

  /// The moment [now] is in, or null when it is not one of Ramadan. [day] must be the day [now]
  /// belongs to. The night before 1 Ramadan counts, the night before Eid does not.
  static RamadanMoment? at({
    required RamadanSeason season,
    required PrayerDay day,
    required DateTime now,
  }) {
    final fajr = day[Prayer.fajr];
    final maghrib = day[Prayer.maghrib];
    final fast = season.dayOfRamadan(day.date);
    if (now.isBefore(fajr)) return _night(fast, fajr);
    if (now.isBefore(maghrib)) {
      return fast == null
          ? null
          : RamadanMoment(
              phase: RamadanPhase.fasting,
              fast: fast,
              until: maghrib,
            );
    }
    final iftarEnds = maghrib.add(const Duration(minutes: iftarMinutes));
    if (fast != null && now.isBefore(iftarEnds)) {
      return RamadanMoment(
        phase: RamadanPhase.iftar,
        fast: fast,
        until: iftarEnds,
      );
    }
    if (!now.isBefore(day.nextFajr)) return null;
    return _night(
      season.dayOfRamadan(day.date.add(const Duration(days: 1))),
      day.nextFajr,
    );
  }

  static RamadanMoment? _night(int? fast, DateTime fajr) => fast == null
      ? null
      : RamadanMoment(phase: RamadanPhase.night, fast: fast, until: fajr);

  @override
  List<Object?> get props => [phase, fast, until];
}
