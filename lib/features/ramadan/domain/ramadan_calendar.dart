import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';

/// One Ramadan: the calendar days it covers, as dates (year, month, day only, in UTC).
class RamadanSeason extends Equatable {
  const RamadanSeason({
    required this.hijriYear,
    required this.start,
    required this.eid,
  });

  /// Days before 1 Ramadan on which the Ramadan decor starts.
  static const atmosphereDaysBefore = 10;

  /// Days after 1 Shawwal on which the Ramadan decor ends (Eid stays decorated).
  static const atmosphereDaysAfterEid = 3;

  final int hijriYear;

  /// 1 Ramadan.
  final DateTime start;

  /// 1 Shawwal (the first day of Eid), the day after the last day of Ramadan.
  final DateTime eid;

  /// Number of days in this Ramadan (29 or 30).
  int get length => eid.difference(start).inDays;

  DateTime get atmosphereStart =>
      start.subtract(const Duration(days: atmosphereDaysBefore));

  /// First day on which the decor is no longer shown.
  DateTime get atmosphereEnd =>
      eid.add(const Duration(days: atmosphereDaysAfterEid));

  /// True from the day before the first of Eid until the decor ends: Eid greetings, not
  /// Ramadan's.
  bool isEidNear(DateTime today) =>
      inAtmosphereWindow(today) &&
      !_day(today).isBefore(eid.subtract(const Duration(days: 1)));

  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Whole days until 1 Ramadan; zero on the day itself, negative after it.
  int daysUntilStart(DateTime today) => start.difference(_day(today)).inDays;

  /// True on every day of Ramadan.
  bool isRamadan(DateTime today) {
    final d = _day(today);
    return !d.isBefore(start) && d.isBefore(eid);
  }

  /// 1 to [length] during Ramadan, otherwise null.
  int? dayOfRamadan(DateTime today) =>
      isRamadan(today) ? _day(today).difference(start).inDays + 1 : null;

  /// True from [atmosphereDaysBefore] days before 1 Ramadan until [atmosphereEnd].
  bool inAtmosphereWindow(DateTime today) {
    final d = _day(today);
    return !d.isBefore(atmosphereStart) && d.isBefore(atmosphereEnd);
  }

  @override
  List<Object?> get props => [hijriYear, start, eid];
}

/// Finds Ramadan from the Hijri calendar the user chose, so the manual correction in
/// [HijriSettings.adjustmentDays] moves it too. Offline; returns null when the reference does not
/// cover the year, never a guess.
class RamadanCalendar {
  const RamadanCalendar({required this.converter, required this.settings});

  final HijriConverter converter;
  final HijriSettings settings;

  static const _shaban = 8;
  static const _ramadan = 9;
  static const _shawwal = 10;

  /// Days around the estimate that are searched: wide enough for the estimate's error and for
  /// the two-day correction either way.
  static const _searchRadius = 40;

  /// Ramadan of [hijriYear], or null when it cannot be found.
  RamadanSeason? seasonOf(int hijriYear) {
    final start = _firstDayOf(hijriYear, _ramadan);
    if (start == null) return null;
    final eid = _firstDayOf(hijriYear, _shawwal);
    if (eid == null) return null;
    return RamadanSeason(hijriYear: hijriYear, start: start, eid: eid);
  }

  /// Whole days until the next 1 Ramadan that has not started yet (at least 1), or null when
  /// the calendar does not cover it. During Ramadan this counts to the following one.
  int? daysUntilNext(DateTime today) {
    final date = DateTime.utc(today.year, today.month, today.day);
    final hijri = converter.convert(date, settings);
    if (hijri == null) return null;
    for (final year in [hijri.year, hijri.year + 1]) {
      final days = seasonOf(year)?.daysUntilStart(date);
      if (days != null && days > 0) return days;
    }
    return null;
  }

  /// Whether [today] is in Shaban, the month before Ramadan (the preparation card starts on
  /// 1 Shaban). False when the calendar does not cover the date.
  bool inShaban(DateTime today) {
    final date = DateTime.utc(today.year, today.month, today.day);
    return converter.convert(date, settings)?.month == _shaban;
  }

  /// The day of the Hijri month on [today], or null when the calendar does not cover it.
  int? dayOfMonth(DateTime today) => converter
      .convert(DateTime.utc(today.year, today.month, today.day), settings)
      ?.day;

  /// The Ramadan to show on [today]: the current or next one, and the one after once the decor
  /// of the last one has ended. Null when the calendar does not cover it.
  RamadanSeason? seasonFor(DateTime today) {
    final date = DateTime.utc(today.year, today.month, today.day);
    final hijri = converter.convert(date, settings);
    if (hijri == null) return null;
    for (final year in [hijri.year - 1, hijri.year, hijri.year + 1]) {
      final season = seasonOf(year);
      if (season != null && date.isBefore(season.atmosphereEnd)) return season;
    }
    return null;
  }

  DateTime? _firstDayOf(int hijriYear, int hijriMonth) {
    // Mean Hijri year of 354.367 days from 16 July 622; the month offset is approximate.
    final estimate = DateTime.utc(622, 7, 16).add(
      Duration(
        days: ((hijriYear - 1) * 354.367 + (hijriMonth - 1) * 29.53).round(),
      ),
    );
    for (var offset = -_searchRadius; offset <= _searchRadius; offset++) {
      final day = estimate.add(Duration(days: offset));
      final hijri = converter.convert(day, settings);
      if (hijri != null &&
          hijri.year == hijriYear &&
          hijri.month == hijriMonth &&
          hijri.day == 1) {
        return day;
      }
    }
    return null;
  }
}
