import 'dart:math' as math;

import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';

/// Where the home screen's sky is in its day, worked out from the place's own prayer times, so
/// the sun rises at that place's sunrise, is highest at Dhuhr and sets at Maghrib, whatever the
/// season or city.
///
/// The sky is described by [stage], a position along [SkyStage.values]: a whole number is exactly
/// that stage, anything between is a blend of the two around it (`2.5` is half way from sunrise to
/// morning). The stages are pinned to the prayer times:
///
/// - night until 50 minutes before Fajr, deep blue at Fajr, sunrise at sunrise;
/// - morning an hour and ten minutes after sunrise, full day half way to Dhuhr, noon at Dhuhr;
/// - afternoon at Asr, the golden hour 50 minutes before Maghrib, sunset at Maghrib;
/// - dusk part way to Isha, and night again at Isha.
class SkyMoment {
  const SkyMoment({required this.stage, this.sun, required this.night});

  /// Works out the sky over [day] (the place's times for its date) at [now].
  factory SkyMoment.at(PrayerDay day, DateTime now) {
    final t = now.toUtc();
    final anchors = _anchors(day);
    double stage;
    if (!t.isAfter(anchors.first)) {
      stage = 0;
    } else if (!t.isBefore(anchors.last)) {
      stage = (anchors.length - 1).toDouble();
    } else {
      stage = 0;
      for (var i = 1; i < anchors.length; i++) {
        if (t.isBefore(anchors[i])) {
          final span = anchors[i].difference(anchors[i - 1]).inMilliseconds;
          final into = t.difference(anchors[i - 1]).inMilliseconds;
          stage = i - 1 + (span <= 0 ? 1.0 : into / span);
          break;
        }
      }
    }
    return SkyMoment(
      stage: stage,
      sun: SunPosition.at(day, t),
      night: _nightness(stage),
    );
  }

  /// The sky by the clock alone, for when no place is saved: [wallClock] is the phone's own time,
  /// and the day is taken as a typical one (Fajr 4:45, sunrise 6:10, Dhuhr 12:00, Asr 15:20,
  /// Maghrib 17:50, Isha 19:10). Only the picture depends on it; no time is shown from it.
  factory SkyMoment.byClock(DateTime wallClock) {
    final date = DateTime.utc(wallClock.year, wallClock.month, wallClock.day);
    DateTime at(int h, int m) => date.add(Duration(hours: h, minutes: m));
    final day = PrayerDay(
      date: date,
      times: {
        Prayer.fajr: at(4, 45),
        Prayer.sunrise: at(6, 10),
        Prayer.dhuhr: at(12, 0),
        Prayer.asr: at(15, 20),
        Prayer.maghrib: at(17, 50),
        Prayer.isha: at(19, 10),
      },
      previousIsha: at(-5, -50),
      nextFajr: at(28, 45),
    );
    return SkyMoment.at(
      day,
      DateTime.utc(
        wallClock.year,
        wallClock.month,
        wallClock.day,
        wallClock.hour,
        wallClock.minute,
      ),
    );
  }

  /// A position along [SkyStage.values], from 0 to `SkyStage.values.length - 1`.
  final double stage;

  /// The sun, while it is above the horizon.
  final SunPosition? sun;

  /// How much of the night is showing, from 0 (day) to 1 (full night): the stars and the moon
  /// fade in and out with it.
  final double night;

  /// The two stages around [stage] and how far between them it is.
  (SkyStage, SkyStage, double) get blend {
    final last = SkyStage.values.length - 1;
    final low = stage.floor().clamp(0, last);
    final high = (low + 1).clamp(0, last);
    return (SkyStage.values[low], SkyStage.values[high], stage - low);
  }

  static List<DateTime> _anchors(PrayerDay day) {
    final fajr = day[Prayer.fajr];
    final sunrise = day[Prayer.sunrise];
    final dhuhr = day[Prayer.dhuhr];
    final asr = day[Prayer.asr];
    final maghrib = day[Prayer.maghrib];
    final isha = day[Prayer.isha];
    DateTime between(DateTime a, DateTime b, double f) => a.add(
      Duration(milliseconds: (b.difference(a).inMilliseconds * f).round()),
    );
    DateTime clampTo(DateTime t, DateTime low, DateTime high) =>
        t.isBefore(low) ? low : (t.isAfter(high) ? high : t);
    final morning = clampTo(
      sunrise.add(const Duration(minutes: 70)),
      sunrise,
      between(sunrise, dhuhr, .45),
    );
    final golden = clampTo(
      maghrib.subtract(const Duration(minutes: 50)),
      asr,
      maghrib,
    );
    return [
      fajr.subtract(const Duration(minutes: 50)), // night
      fajr, // dawn
      sunrise, // sunrise
      morning, // morning
      between(morning, dhuhr, .5), // day
      dhuhr, // noon
      asr, // afternoon
      golden, // golden hour
      maghrib, // sunset
      between(maghrib, isha, .6), // dusk
      isha, // night
    ];
  }

  // Full night at both ends, none from sunrise to sunset, a fade through dawn and dusk.
  static double _nightness(double stage) {
    final s = stage;
    if (s <= 0 || s >= 10) return 1;
    if (s < 2) return 1 - s / 2;
    if (s <= 8) return 0;
    return (s - 8) / 2;
  }
}

/// The sky's stages through a day, in order. [SkyMoment.stage] runs along them.
enum SkyStage {
  night,
  dawn,
  sunrise,
  morning,
  day,
  noon,
  afternoon,
  golden,
  sunset,
  dusk,
  nightAgain,
}

/// The sun on its arc across the sky.
class SunPosition {
  const SunPosition({required this.across, required this.height});

  /// The sun at [now], or `null` while it is below the horizon (before sunrise, after Maghrib).
  static SunPosition? at(PrayerDay day, DateTime now) {
    final t = now.toUtc();
    final rise = day[Prayer.sunrise];
    final noon = day[Prayer.dhuhr];
    final set = day[Prayer.maghrib];
    if (t.isBefore(rise) || t.isAfter(set) || !set.isAfter(rise)) return null;
    final across =
        t.difference(rise).inMilliseconds / set.difference(rise).inMilliseconds;
    // Rising until Dhuhr, setting after it: each half is its own quarter sine, so the top of the
    // arc is at Dhuhr even when the morning and the afternoon are not the same length.
    final double part;
    if (t.isBefore(noon)) {
      final span = noon.difference(rise).inMilliseconds;
      part = span <= 0 ? 1 : t.difference(rise).inMilliseconds / span;
    } else {
      final span = set.difference(noon).inMilliseconds;
      part = span <= 0 ? 1 : set.difference(t).inMilliseconds / span;
    }
    return SunPosition(
      across: across.clamp(0.0, 1.0),
      height: math.sin(part.clamp(0.0, 1.0) * math.pi / 2),
    );
  }

  /// How far along its way it is: 0 at sunrise (in the east), 1 at Maghrib (in the west).
  final double across;

  /// How high it is: 0 on the horizon, 1 at its highest, at Dhuhr.
  final double height;
}

/// The moon's shape on a day of the Hijri month, so the sky shows the crescent, the half moon or
/// the full moon the user would see outside. The Hijri month starts with the new crescent, so day 1
/// is a thin sliver, about day 14 or 15 is full, and the last days are a thin waning crescent.
class MoonPhase {
  const MoonPhase({required this.lit, required this.waxing});

  factory MoonPhase.ofHijriDay(int day) {
    const synodic = 29.530588;
    final age = (day.clamp(1, 30) - 1) + 1.0;
    final angle = 2 * math.pi * age / synodic;
    return MoonPhase(lit: (1 - math.cos(angle)) / 2, waxing: age < synodic / 2);
  }

  /// The share of the disc that is lit, from 0 (new) to 1 (full).
  final double lit;

  /// Growing (lit on the side of the setting sun) rather than shrinking.
  final bool waxing;
}
