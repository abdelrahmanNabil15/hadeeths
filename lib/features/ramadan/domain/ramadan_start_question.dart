import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

/// Asks which day Ramadan starts where the user is, because many countries announce it after
/// sighting the moon and no calendar can know that. The answer becomes the Hijri day correction,
/// so the countdown, the reminders and the widgets all follow it.
class RamadanStartQuestion extends Equatable {
  const RamadanStartQuestion({required this.season, required this.settings});

  final RamadanSeason season;
  final HijriSettings settings;

  /// The question to ask at [now], or null. It is asked from Maghrib on the eve of the calendar's
  /// 1 Ramadan until the end of the day after it, once a year. [today] is the calendar day at the
  /// user's place and [maghrib] its sunset.
  static RamadanStartQuestion? at({
    required RamadanSeason season,
    required HijriSettings settings,
    required DateTime today,
    required DateTime maghrib,
    required DateTime now,
  }) {
    if (settings.confirmedRamadan == season.hijriYear) return null;
    final left = season.daysUntilStart(today);
    if (left > 1 || left < -1) return null;
    if (left == 1 && now.isBefore(maghrib)) return null;
    return RamadanStartQuestion(season: season, settings: settings);
  }

  /// The day the calendar has, and the ones on either side the correction can still reach.
  List<DateTime> get days => [
    for (final offset in [-1, 0, 1])
      if ((settings.adjustmentDays - offset).abs() <=
          HijriSettings.maxAdjustmentDays)
        season.start.add(Duration(days: offset)),
  ];

  /// The settings with Ramadan starting on [first], one of [days]. A later start needs the
  /// calendar moved back.
  HijriSettings answer(DateTime first) => settings.copyWith(
    adjustmentDays:
        settings.adjustmentDays - first.difference(season.start).inDays,
    confirmedRamadan: season.hijriYear,
  );

  @override
  List<Object?> get props => [season, settings];
}
