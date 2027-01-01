import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';

/// The Ramadan calendar for the user's Hijri choices (reference and manual correction); the
/// defaults when the prayer section is not available.
Future<RamadanCalendar> ramadanCalendar(PrayerServices? prayer) async {
  var settings = HijriSettings();
  if (prayer != null) {
    try {
      settings = (await prayer.preferences.load()).hijri;
    } on Object {
      // Fall back to the defaults: a count of days is better than none.
    }
  }
  return RamadanCalendar(
    converter: prayer?.hijri ?? const HijriCoreConverter(),
    settings: settings,
  );
}

/// Days until the next Ramadan, read from the saved Hijri choices each time it is asked.
NextRamadanDays nextRamadanDaysFor(PrayerServices? prayer) =>
    (today) async => (await ramadanCalendar(prayer)).daysUntilNext(today);

/// The days of Ramadan a khatma can still use: from today when it has started, or the whole of the
/// next one.
KhatmaSeasonOf khatmaSeasonFor(PrayerServices? prayer) => (today) async {
  final calendar = await ramadanCalendar(prayer);
  var season = calendar.seasonFor(today.date);
  if (season != null && !today.date.isBefore(season.eid)) {
    season = calendar.seasonOf(season.hijriYear + 1);
  }
  if (season == null) return null;
  final first = DayKey.fromWallClock(season.start);
  return (
    start: first.isBefore(today) ? today : first,
    end: DayKey.fromWallClock(season.eid).addDays(-1),
  );
};

/// As [nextRamadanDaysFor], but null in Ramadan and the days of Eid, when a count to the one after
/// has no place on the screen.
NextRamadanDays comingRamadanDaysFor(PrayerServices? prayer) =>
    (today) async => _daysToComing(await ramadanCalendar(prayer), today);

int? _daysToComing(RamadanCalendar calendar, DateTime today) {
  final season = calendar.seasonFor(today);
  return season == null || season.daysUntilStart(today) <= 0
      ? null
      : season.daysUntilStart(today);
}

/// What the preparation screens need to know about the date: days to the coming Ramadan, and
/// whether it is Ramadan now.
RamadanFacts ramadanFactsFor(PrayerServices? prayer) => (today) async {
  final calendar = await ramadanCalendar(prayer);
  return (
    daysToRamadan: _daysToComing(calendar, today),
    inRamadan: calendar.seasonFor(today)?.isRamadan(today) ?? false,
  );
};

/// Where today stands among the occasions a verse can be filmed for.
Future<OccasionDay> Function() occasionDayFor(PrayerServices? prayer) =>
    () async {
      final now = (prayer?.clock ?? const SystemClock()).now().toLocal();
      final today = DateTime.utc(now.year, now.month, now.day);
      final calendar = await ramadanCalendar(prayer);
      final season = calendar.seasonFor(today);
      return OccasionDay(
        daysToRamadan: _daysToComing(calendar, today),
        inRamadan: season?.isRamadan(today) ?? false,
        // From the day before the night of the 21st.
        inLastTen: (season?.dayOfRamadan(today) ?? 0) >= 20,
        eid: season?.isEidNear(today) ?? false,
        friday: today.weekday == DateTime.friday,
      );
    };

/// Whether Eid greetings are the ones to offer first now.
Future<bool> Function() eidNearFor(PrayerServices? prayer) => () async {
  final now = (prayer?.clock ?? const SystemClock()).now().toLocal();
  final today = DateTime.utc(now.year, now.month, now.day);
  final season = (await ramadanCalendar(prayer)).seasonFor(today);
  return season?.isEidNear(today) ?? false;
};
