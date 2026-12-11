import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/tracker/presentation/widgets/prayer_sky.dart';

/// WCAG relative luminance of an sRGB colour.
double _luminance(int argb) {
  double channel(int shift) {
    final c = ((argb >> shift) & 0xFF) / 255;
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4) as double;
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

void main() {
  test('the sky follows the prayer whose time it is', () {
    expect(SkyPhase.of(current: Prayer.fajr, hour: 12), SkyPhase.dawn);
    expect(SkyPhase.of(current: Prayer.sunrise, hour: 0), SkyPhase.morning);
    expect(SkyPhase.of(current: Prayer.dhuhr, hour: 0), SkyPhase.noon);
    expect(SkyPhase.of(current: Prayer.asr, hour: 0), SkyPhase.afternoon);
    expect(SkyPhase.of(current: Prayer.maghrib, hour: 0), SkyPhase.sunset);
    expect(SkyPhase.of(current: Prayer.isha, hour: 12), SkyPhase.night);
  });

  test('without the times it follows the clock', () {
    expect(SkyPhase.of(hour: 5), SkyPhase.dawn);
    expect(SkyPhase.of(hour: 8), SkyPhase.morning);
    expect(SkyPhase.of(hour: 13), SkyPhase.noon);
    expect(SkyPhase.of(hour: 16), SkyPhase.afternoon);
    expect(SkyPhase.of(hour: 18), SkyPhase.sunset);
    expect(SkyPhase.of(hour: 22), SkyPhase.night);
    expect(SkyPhase.of(hour: 2), SkyPhase.night);
  });

  test('white text keeps 4.5:1 or more on every colour of every sky', () {
    for (final phase in SkyPhase.values) {
      for (final color in phase.colors) {
        final ratio = 1.05 / (_luminance(color.toARGB32()) + 0.05);
        expect(ratio, greaterThan(4.5), reason: '$phase $color');
      }
    }
  });
}
