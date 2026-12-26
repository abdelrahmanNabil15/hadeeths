import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_moment.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// How long the widget says it is time for iftar before it starts counting to the end of suhoor.
const widgetIftarMinutes = RamadanMoment.iftarMinutes;

/// The extra lines that turn the home-screen widget into a living sky. The widget has no Hijri
/// and no language logic: it finds the line for the moment it draws and shows what the line says.
///
/// ```text
/// day\t<six UTC milliseconds: Fajr, sunrise, Dhuhr, Asr, Maghrib, Isha>          (colours the sky)
/// sky\t<from>\t<to>\t<arc start>\t<kind>\t<day>\t<of>\t<heading>\t<main>\t<footer>\t<caption>
/// ```
///
/// Every day has a `prayer` line from each prayer to the next: it counts down to `to`, its day is that
/// of the Hijri month (the shape of the moon), its footer the time and its caption name and time.
/// With [ramadan] other lines lie over those, and the widget prefers them.
///
/// Their kinds: `before` (the last ten days before Ramadan; day = days left, of = ten), `fast` (Fajr to
/// Maghrib; counts down to `to`), `iftar` (just after Maghrib), `night` (counts down to Fajr; its
/// day is the coming fast) and `eid`. An empty main text means "count down to `to`"; an empty
/// footer means "the next prayer". A time covered by no line shows the plain widget.
///
/// Countdown and fasting times use Latin digits, as the imsakiya does.
List<String> widgetSkyLines({
  required RamadanCalendar calendar,
  required TimeZoneRules zone,
  required AppLocalizations l10n,
  required bool use24Hour,
  required DateTime today,
  required int days,
  required bool ramadan,

  /// The times of a local date, or null when they cannot be worked out.
  required PrayerDay? Function(DateTime date) dayOf,
}) {
  const oneDay = Duration(days: 1);
  final season = ramadan ? calendar.seasonFor(today) : null;
  final arabic = l10n.localeName.startsWith('ar');
  String clean(String s) => s.replaceAll(RegExp(r'[\t\r\n]'), ' ');
  String clock(DateTime at) => formatClock(
    zone.wallClockAt(at),
    arabic: arabic,
    use24Hour: use24Hour,
    digits: const Digits(arabicIndic: false),
  );
  String at(PrayerDay day, Prayer prayer) =>
      '${prayerName(l10n, prayer)} ${clock(day[prayer])}';

  final lines = <String>[];
  void sky(
    DateTime from,
    DateTime to,
    String kind, {
    DateTime? arcFrom,
    required int day,
    required int of,
    String heading = '',
    String main = '',
    String footer = '',
    String caption = '',
  }) {
    if (!to.isAfter(from)) return;
    lines.add(
      [
        'sky',
        from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
        (arcFrom ?? from).millisecondsSinceEpoch,
        kind,
        day,
        of,
        for (final text in [heading, main, footer, caption]) clean(text),
      ].join('\t'),
    );
  }

  DateTime? previous;
  // From yesterday, whose night may still be running.
  for (var i = -1; i < days; i++) {
    final date = today.add(oneDay * i);
    final day = dayOf(date);
    if (day == null) continue;
    lines.add(
      [
        'day',
        for (final p in Prayer.values) day[p].millisecondsSinceEpoch,
      ].join('\t'),
    );
    for (final prayer in Prayer.values) {
      if (previous != null) {
        sky(
          previous,
          day[prayer],
          'prayer',
          day: calendar.dayOfMonth(date) ?? 0,
          of: 0,
          heading: l10n.widgetPrayerIn(prayerName(l10n, prayer)),
          footer: clock(day[prayer]),
          caption: at(day, prayer),
        );
      }
      previous = day[prayer];
    }
    if (season == null) continue;
    final midnight = zone.utcFromWallClock(date);
    final nextMidnight = zone.utcFromWallClock(date.add(oneDay));
    final maghrib = day[Prayer.maghrib];
    final left = season.daysUntilStart(date);
    final fast = season.dayOfRamadan(date);

    if (left > 0 && left <= RamadanSeason.atmosphereDaysBefore) {
      sky(
        midnight,
        // The night before the first fast already has its suhoor.
        left == 1 ? maghrib : nextMidnight,
        'before',
        day: left,
        of: RamadanSeason.atmosphereDaysBefore,
        heading: l10n.widgetRamadanIn,
        main: l10n.widgetDaysLeft(left),
      );
    }
    if (fast != null) {
      sky(
        day[Prayer.fajr],
        maghrib,
        'fast',
        day: fast,
        of: season.length,
        heading: l10n.widgetIftarIn,
        footer: at(day, Prayer.maghrib),
        caption: l10n.widgetRamadanDay(fast),
      );
    }
    final iftarEnds = maghrib.add(const Duration(minutes: widgetIftarMinutes));
    if (fast != null) {
      sky(
        maghrib,
        iftarEnds,
        'iftar',
        day: fast,
        of: season.length,
        heading: at(day, Prayer.maghrib),
        main: l10n.widgetIftarNow,
        caption: l10n.widgetRamadanDay(fast),
      );
    }
    final tomorrow = date.add(oneDay);
    final nextFast = season.dayOfRamadan(tomorrow);
    final next = nextFast == null ? null : dayOf(tomorrow);
    if (nextFast != null && next != null) {
      sky(
        fast == null ? maghrib : iftarEnds,
        next[Prayer.fajr],
        'night',
        arcFrom: maghrib,
        day: nextFast,
        of: season.length,
        heading: l10n.widgetSuhoorEndsIn,
        footer: at(next, Prayer.fajr),
        caption: l10n.widgetRamadanDay(nextFast),
      );
    }
    if (!date.isBefore(season.eid) && date.isBefore(season.atmosphereEnd)) {
      sky(
        // Not at the last iftar: the night the new moon is looked for stays an ordinary one.
        date == season.eid ? day[Prayer.fajr] : midnight,
        nextMidnight,
        'eid',
        day: date.difference(season.eid).inDays + 1,
        of: RamadanSeason.atmosphereDaysAfterEid,
        main: l10n.widgetEid,
      );
    }
  }
  return lines;
}
