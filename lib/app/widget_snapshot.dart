import 'package:mynewapp/app/widget_sky.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/place_zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// First line of every snapshot; the widget ignores anything else.
const widgetSnapshotHeader = 'hadeeths-widget 1';

/// How many days of times the widget gets: it stays right this long without the app being opened.
const widgetSnapshotDays = 7;

/// The same with the Ramadan sky, whose reader may not open the app for a while.
const widgetSkyDays = 14;

/// What the Android widget shows, as plain lines (the Kotlin side has no locale logic and no JSON):
///
/// ```text
/// hadeeths-widget 1
/// <heading, for example "Next prayer">
/// <label before the following one, for example "Then">
/// <UTC milliseconds>\t<name>\t<time as shown in the app>   (one line per time, oldest first)
/// ```
///
/// Names and times are in the app's language, digits and clock style. No place name and no
/// coordinates: a home screen can be seen by others. Null when no place is set.
///
/// With [ramadan], the lines of [widgetSkyLines] follow; a widget that does not know them skips them.
String? buildWidgetSnapshot({
  required PrayerPreferences preferences,
  required PrayerTimesCalculator calculator,
  required AppLocalizations l10n,
  required Digits digits,
  required bool use24Hour,
  required DateTime now,
  RamadanCalendar? ramadan,
}) {
  final place = preferences.location;
  if (place == null) return null;
  final zone = zoneForPlace(place);
  final today = zone.localDateAt(now);
  final arabic = l10n.localeName.startsWith('ar');
  String clean(String s) => s.replaceAll(RegExp(r'[\t\r\n]'), ' ');
  final lines = <String>[
    widgetSnapshotHeader,
    clean(l10n.nextPrayerLabel),
    clean(l10n.widgetThen),
  ];
  PrayerDay? dayOf(DateTime date) {
    final result = calculator.calculate(
      location: place.point,
      date: date,
      settings: preferences.settings,
    );
    return result is Success<PrayerDay> ? result.value : null;
  }

  final days = ramadan == null ? widgetSnapshotDays : widgetSkyDays;
  for (var i = 0; i < days; i++) {
    final day = dayOf(today.add(Duration(days: i)));
    if (day == null) continue;
    for (final prayer in Prayer.values) {
      final at = day[prayer];
      final time = formatClock(
        zone.wallClockAt(at),
        arabic: arabic,
        use24Hour: use24Hour,
        digits: digits,
      );
      lines.add(
        '${at.millisecondsSinceEpoch}\t${clean(prayerName(l10n, prayer))}\t${clean(time)}',
      );
    }
  }
  if (ramadan != null) {
    lines.addAll(
      widgetSkyLines(
        calendar: ramadan,
        zone: zone,
        l10n: l10n,
        use24Hour: use24Hour,
        today: today,
        days: days,
        dayOf: dayOf,
      ),
    );
  }
  return lines.join('\n');
}
