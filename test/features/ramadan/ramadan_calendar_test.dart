import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

RamadanCalendar _calendar({
  HijriReference reference = HijriReference.ummAlQura,
  int adjustment = 0,
}) => RamadanCalendar(
  converter: const HijriCoreConverter(),
  settings: HijriSettings(reference: reference, adjustmentDays: adjustment),
);

void main() {
  group('seasonOf', () {
    test('1 Ramadan 1448 is 8 February 2027 (Umm al-Qura)', () {
      final season = _calendar().seasonOf(1448)!;
      expect(season.start, DateTime.utc(2027, 2, 8));
      expect(season.length, anyOf(29, 30));
      expect(season.eid, season.start.add(Duration(days: season.length)));
    });

    test('FCNA gives the same start for 1448', () {
      expect(
        _calendar(reference: HijriReference.fcna).seasonOf(1448)!.start,
        DateTime.utc(2027, 2, 8),
      );
    });

    test('the manual correction moves Ramadan the opposite way', () {
      expect(
        _calendar(adjustment: 1).seasonOf(1448)!.start,
        DateTime.utc(2027, 2, 7),
      );
      expect(
        _calendar(adjustment: -2).seasonOf(1448)!.start,
        DateTime.utc(2027, 2, 10),
      );
      expect(
        _calendar(adjustment: 2).seasonOf(1448)!.start,
        DateTime.utc(2027, 2, 6),
      );
    });

    test('a year outside the reference gives null', () {
      expect(_calendar().seasonOf(1600), isNull);
      expect(_calendar().seasonOf(1200), isNull);
    });
  });

  group('season days', () {
    final season = _calendar().seasonOf(1448)!;

    test('counts down to 1 Ramadan', () {
      expect(season.daysUntilStart(DateTime(2027, 2, 1, 23, 30)), 7);
      expect(season.daysUntilStart(DateTime(2027, 2, 8)), 0);
      expect(season.daysUntilStart(DateTime(2027, 2, 9)), -1);
    });

    test('day of Ramadan runs from 1 to the length, then null', () {
      expect(season.dayOfRamadan(DateTime(2027, 2, 7)), isNull);
      expect(season.dayOfRamadan(DateTime(2027, 2, 8)), 1);
      expect(season.dayOfRamadan(DateTime(2027, 2, 9)), 2);
      final last = season.eid.subtract(const Duration(days: 1));
      expect(season.dayOfRamadan(last), season.length);
      expect(season.isRamadan(season.eid), isFalse);
      expect(season.dayOfRamadan(season.eid), isNull);
    });

    test('decor window: 10 days before to 3 days into Shawwal', () {
      expect(season.inAtmosphereWindow(DateTime(2027, 1, 28)), isFalse);
      expect(season.inAtmosphereWindow(DateTime(2027, 1, 29)), isTrue);
      expect(season.inAtmosphereWindow(season.eid), isTrue);
      final lastDecorDay = season.eid.add(const Duration(days: 2));
      expect(season.inAtmosphereWindow(lastDecorDay), isTrue);
      expect(season.inAtmosphereWindow(season.atmosphereEnd), isFalse);
    });
  });

  group('seasonFor', () {
    test('before Ramadan 1448 it is 1448', () {
      expect(_calendar().seasonFor(DateTime(2026, 12, 21))!.hijriYear, 1448);
    });

    test('during Ramadan it is the current one', () {
      expect(_calendar().seasonFor(DateTime(2027, 2, 20))!.hijriYear, 1448);
    });

    test('once the decor has ended it moves to the next year', () {
      final calendar = _calendar();
      final end = calendar.seasonOf(1448)!.atmosphereEnd;
      expect(calendar.seasonFor(end)!.hijriYear, 1449);
      expect(
        calendar.seasonFor(end.subtract(const Duration(days: 1)))!.hijriYear,
        1448,
      );
    });

    test('early in Muharram after Ramadan is still the next one', () {
      expect(_calendar().seasonFor(DateTime(2027, 7, 1))!.hijriYear, 1449);
    });
  });

  group('daysUntilNext', () {
    test('counts to 1 Ramadan 1448', () {
      expect(_calendar().daysUntilNext(DateTime(2027, 2, 1)), 7);
      expect(_calendar().daysUntilNext(DateTime(2026, 12, 21)), 49);
    });

    test('on the first day and during Ramadan it counts to the next one', () {
      final next = _calendar().seasonOf(1449)!;
      final today = DateTime(2027, 2, 8);
      expect(
        _calendar().daysUntilNext(today),
        next.start.difference(DateTime.utc(2027, 2, 8)).inDays,
      );
    });
  });

  group('inShaban', () {
    test('is true from 1 Shaban to the eve of Ramadan, 29 or 30 days', () {
      final calendar = _calendar();
      final ramadan = DateTime.utc(2027, 2, 8);
      final days = <DateTime>[
        for (
          var d = DateTime.utc(2027, 1, 1);
          d.isBefore(ramadan.add(const Duration(days: 3)));
          d = d.add(const Duration(days: 1))
        )
          d,
      ];
      final shaban = days.where(calendar.inShaban).toList();
      expect(shaban.last, ramadan.subtract(const Duration(days: 1)));
      expect(ramadan.difference(shaban.first).inDays, anyOf(29, 30));
      expect(calendar.inShaban(ramadan), isFalse);
      expect(calendar.inShaban(DateTime.utc(2026, 12, 21)), isFalse);
    });
  });
}
