import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/calculation_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_times_calculator.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

class _Failing implements PrayerTimesCalculator {
  _Failing({this.after = 0});

  /// Number of days that work before it starts failing.
  final int after;
  int calls = 0;

  @override
  Result<PrayerDay> calculate({
    required GeoPoint location,
    required DateTime date,
    required CalculationSettings settings,
  }) {
    calls++;
    if (calls > after) return const Err(Failure(FailureKind.unexpected));
    return const AdhanPrayerTimesCalculator().calculate(
      location: location,
      date: date,
      settings: settings,
    );
  }
}

RamadanSeason _season() => RamadanCalendar(
  converter: const HijriCoreConverter(),
  settings: HijriSettings(),
).seasonOf(1448)!;

Imsakiya? _build({PrayerTimesCalculator? calculator}) => Imsakiya.build(
  season: _season(),
  calculator: calculator ?? const AdhanPrayerTimesCalculator(),
  location: GeoPoint(30.06, 31.25),
  settings: CalculationSettings(),
  zone: const FixedOffsetZone(Duration(hours: 2)),
);

void main() {
  group('Imsakiya.build', () {
    test('has one row per day of Ramadan, in order, from 8 February 2027', () {
      final table = _build()!;
      expect(table.rows.length, _season().length);
      expect(table.rows.first.date, DateTime.utc(2027, 2, 8));
      expect(table.rows.first.ramadanDay, 1);
      expect(table.rows.last.ramadanDay, table.rows.length);
      for (var i = 1; i < table.rows.length; i++) {
        expect(table.rows[i].date.difference(table.rows[i - 1].date).inDays, 1);
        expect(table.rows[i].ramadanDay, table.rows[i - 1].ramadanDay + 1);
      }
    });

    test('Cairo times are plausible and drift the way a month does', () {
      final table = _build()!;
      final first = table.rows.first;
      final last = table.rows.last;
      // Fajr about 5:00 and Maghrib about 17:40 local at the start of February.
      expect(first.fajr.hour, anyOf(4, 5));
      expect(first.maghrib.hour, 17);
      // Fajr gets earlier and Maghrib later through February and March.
      expect(
        last.fajr.hour * 60 + last.fajr.minute,
        lessThan(first.fajr.hour * 60 + first.fajr.minute),
      );
      expect(
        last.maghrib.hour * 60 + last.maghrib.minute,
        greaterThan(first.maghrib.hour * 60 + first.maghrib.minute),
      );
      for (final row in table.rows) {
        expect(row.fajr.isBefore(row.maghrib), isTrue);
      }
    });

    test('the zone moves the times, not the dates', () {
      final cairo = _build()!;
      final shifted = Imsakiya.build(
        season: _season(),
        calculator: const AdhanPrayerTimesCalculator(),
        location: GeoPoint(30.06, 31.25),
        settings: CalculationSettings(),
        zone: const FixedOffsetZone(Duration(hours: 3)),
      )!;
      expect(
        shifted.rows.first.fajr.difference(cairo.rows.first.fajr),
        const Duration(hours: 1),
      );
      expect(shifted.rows.first.date, cairo.rows.first.date);
    });

    test('returns null when the first day cannot be calculated', () {
      expect(_build(calculator: _Failing()), isNull);
    });

    test('returns null when only a later day fails: no table with a gap', () {
      expect(_build(calculator: _Failing(after: 12)), isNull);
    });
  });

  group('rowFor', () {
    test('finds today inside Ramadan, null outside it', () {
      final table = _build()!;
      expect(table.rowFor(DateTime.utc(2027, 2, 19))!.ramadanDay, 12);
      expect(table.rowFor(DateTime.utc(2027, 2, 19, 23, 30))!.ramadanDay, 12);
      expect(table.rowFor(DateTime.utc(2027, 2, 7)), isNull);
      expect(table.rowFor(table.season.eid), isNull);
    });
  });
}
