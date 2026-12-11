import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';
import 'package:mynewapp/features/home/presentation/widgets/home_sky.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';

/// A Cairo-like October day, in UTC (Cairo is UTC+3 then).
final _date = DateTime.utc(2026, 10, 9);
DateTime _at(int h, int m) => _date.add(Duration(hours: h - 3, minutes: m));

final _day = PrayerDay(
  date: _date,
  times: {
    Prayer.fajr: _at(5, 10),
    Prayer.sunrise: _at(6, 35),
    Prayer.dhuhr: _at(12, 30),
    Prayer.asr: _at(15, 50),
    Prayer.maghrib: _at(18, 25),
    Prayer.isha: _at(19, 40),
  },
  previousIsha: _at(-5, -20),
  nextFajr: _at(29, 10),
);

SkyMoment _sky(int h, int m) => SkyMoment.at(_day, _at(h, m));

void main() {
  group('the stage follows the place’s prayer times', () {
    test('night in the small hours, dawn at Fajr, sunrise at sunrise', () {
      expect(_sky(2, 0).stage, 0);
      expect(_sky(5, 10).stage, closeTo(SkyStage.dawn.index, 1e-9));
      expect(_sky(6, 35).stage, closeTo(SkyStage.sunrise.index, 1e-9));
    });

    test('noon at Dhuhr, afternoon at Asr, sunset at Maghrib', () {
      expect(_sky(12, 30).stage, closeTo(SkyStage.noon.index, 1e-9));
      expect(_sky(15, 50).stage, closeTo(SkyStage.afternoon.index, 1e-9));
      expect(_sky(18, 25).stage, closeTo(SkyStage.sunset.index, 1e-9));
    });

    test('night again from Isha', () {
      expect(_sky(19, 40).stage, SkyStage.nightAgain.index);
      expect(_sky(23, 0).stage, SkyStage.nightAgain.index);
    });

    test('it only ever moves forward through the day', () {
      var last = -1.0;
      for (var minutes = 0; minutes < 24 * 60; minutes += 5) {
        final stage = SkyMoment.at(
          _day,
          _at(0, 0).add(Duration(minutes: minutes)),
        ).stage;
        expect(stage, greaterThanOrEqualTo(last), reason: '$minutes min');
        last = stage;
      }
    });

    test('dark at night, none of it by day', () {
      expect(_sky(1, 0).night, 1);
      expect(_sky(10, 0).night, 0);
      expect(_sky(14, 0).night, 0);
      expect(_sky(21, 0).night, 1);
      // Part way at dawn and dusk.
      expect(_sky(5, 30).night, inExclusiveRange(0, 1));
      expect(_sky(19, 0).night, inExclusiveRange(0, 1));
    });
  });

  group('the sun', () {
    test('is not up before sunrise or after Maghrib', () {
      expect(_sky(5, 30).sun, isNull);
      expect(_sky(18, 40).sun, isNull);
    });

    test('rises in the east, is highest at Dhuhr, and sets in the west', () {
      final rise = _sky(6, 35).sun!;
      final noon = _sky(12, 30).sun!;
      final set = _sky(18, 25).sun!;
      expect(rise.across, closeTo(0, 1e-9));
      expect(rise.height, closeTo(0, 1e-9));
      expect(noon.height, closeTo(1, 1e-9));
      expect(set.across, closeTo(1, 1e-9));
      expect(set.height, closeTo(0, 1e-9));
    });

    test(
      'moves across steadily and is lower in the afternoon than at noon',
      () {
        final morning = _sky(9, 0).sun!;
        final afternoon = _sky(15, 50).sun!;
        expect(morning.across, lessThan(afternoon.across));
        expect(afternoon.height, inExclusiveRange(0, 1));
        expect(morning.height, inExclusiveRange(0, 1));
      },
    );
  });

  group('the moon', () {
    test('a thin waxing crescent early in the month, full in the middle', () {
      final early = MoonPhase.ofHijriDay(2);
      final full = MoonPhase.ofHijriDay(15);
      final late = MoonPhase.ofHijriDay(27);
      expect(early.waxing, isTrue);
      expect(early.lit, lessThan(0.15));
      expect(full.lit, greaterThan(0.95));
      expect(late.waxing, isFalse);
      expect(late.lit, lessThan(0.3));
    });
  });

  test('without a place the sky follows the phone’s clock', () {
    expect(SkyMoment.byClock(DateTime(2026, 10, 9, 2)).stage, 0);
    expect(
      SkyMoment.byClock(DateTime(2026, 10, 9, 12)).stage,
      closeTo(SkyStage.noon.index, 1e-9),
    );
    expect(SkyMoment.byClock(DateTime(2026, 10, 9, 13)).sun, isNotNull);
    expect(
      SkyMoment.byClock(DateTime(2026, 10, 9, 21)).stage,
      SkyStage.nightAgain.index,
    );
  });

  group('the headline stays readable over every sky', () {
    const ink = Color(0xFFFFFBF2);
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    Color skyAt(List<Color> colors, double y) {
      const stops = SkyPalette.stops;
      for (var i = 1; i < stops.length; i++) {
        if (y <= stops[i]) {
          final t = (y - stops[i - 1]) / (stops[i] - stops[i - 1]);
          return Color.lerp(colors[i - 1], colors[i], t)!;
        }
      }
      return colors.last;
    }

    for (final stage in SkyStage.values) {
      test(stage.name, () {
        final colors = SkyPalette.colors[stage]!;
        // The text sits in the top half, under the full shade.
        for (var y = 0.0; y <= SkyPalette.shadeFull; y += 0.02) {
          final under = Color.alphaBlend(
            const Color(0xFF000000).withValues(alpha: SkyPalette.shadeAlpha),
            skyAt(colors, y),
          );
          expect(
            contrast(ink, under),
            greaterThanOrEqualTo(4.5),
            reason: 'at ${(y * 100).round()}% of the sky',
          );
        }
      });
    }
  });
}
