import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';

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

/// What the preparation screens need to know about the date: days to the next Ramadan and
/// whether it is Shaban now.
RamadanFacts ramadanFactsFor(PrayerServices? prayer) => (today) async {
  final calendar = await ramadanCalendar(prayer);
  return (
    daysToRamadan: calendar.daysUntilNext(today),
    inShaban: calendar.inShaban(today),
  );
};
