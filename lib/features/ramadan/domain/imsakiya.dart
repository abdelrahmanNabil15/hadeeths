import 'package:equatable/equatable.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/calculation_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_times_calculator.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

/// One day of the table: the day of Ramadan, the calendar date, and Fajr and Maghrib as local
/// wall-clock values (UTC-flagged carriers; see `ZoneConversions`).
class ImsakiyaRow extends Equatable {
  const ImsakiyaRow({
    required this.ramadanDay,
    required this.date,
    required this.fajr,
    required this.maghrib,
  });

  /// 1 to the length of Ramadan.
  final int ramadanDay;

  /// The calendar date (year, month, day; UTC carrier).
  final DateTime date;

  /// Local wall-clock Fajr: the end of the pre-dawn meal's time as the calculation gives it.
  final DateTime fajr;

  /// Local wall-clock Maghrib: the time of iftar as the calculation gives it.
  final DateTime maghrib;

  @override
  List<Object?> get props => [ramadanDay, date, fajr, maghrib];
}

/// The whole month for one place. Times are calculated on the device from the user's saved place
/// and method, so they are the same ones the prayer screen shows. They are approximate.
class Imsakiya extends Equatable {
  const Imsakiya({required this.season, required this.rows});

  final RamadanSeason season;
  final List<ImsakiyaRow> rows;

  /// The row for [today] (a date), or null outside Ramadan.
  ImsakiyaRow? rowFor(DateTime today) {
    final d = DateTime.utc(today.year, today.month, today.day);
    for (final row in rows) {
      if (row.date == d) return row;
    }
    return null;
  }

  @override
  List<Object?> get props => [season, rows];

  /// Calculates every day of [season], or returns null when any day cannot be calculated
  /// sensibly (for example inside the polar circle): a table with a gap or an invented time is
  /// worse than none.
  static Imsakiya? build({
    required RamadanSeason season,
    required PrayerTimesCalculator calculator,
    required GeoPoint location,
    required CalculationSettings settings,
    required TimeZoneRules zone,
  }) {
    final rows = <ImsakiyaRow>[];
    for (var i = 0; i < season.length; i++) {
      final date = season.start.add(Duration(days: i));
      final result = calculator.calculate(
        location: location,
        date: date,
        settings: settings,
      );
      if (result is! Success<PrayerDay>) return null;
      final day = result.value;
      if (!day.isConsistent) return null;
      rows.add(
        ImsakiyaRow(
          ramadanDay: i + 1,
          date: date,
          fajr: zone.wallClockAt(day[Prayer.fajr]),
          maghrib: zone.wallClockAt(day[Prayer.maghrib]),
        ),
      );
    }
    return Imsakiya(season: season, rows: rows);
  }
}
