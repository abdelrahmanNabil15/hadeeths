// Renders Home at six moments of Ramadan for visual review (not part of the normal test run).
//
//   flutter test test_screens/home_ramadan_test.dart
//
// Images land in `build/screens/home_ramadan/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../test/support/fake_backend.dart';
import '../test/support/prayer_fakes.dart';
import '../test/support/test_app.dart';
import '../test/support/tracker_fakes.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// In Cairo (UTC+2): when the first day is asked for, then 12 Ramadan 1448.
final _moments = {
  'start_eve': DateTime.utc(2027, 2, 7, 17, 30, 10),
  'start_day': DateTime.utc(2027, 2, 8, 10, 30, 10),
  'noon': DateTime.utc(2027, 2, 19, 10, 30, 14),
  'before_iftar': DateTime.utc(2027, 2, 19, 15, 20, 28),
  'iftar': DateTime.utc(2027, 2, 19, 15, 55),
  'night': DateTime.utc(2027, 2, 19, 20, 12, 42),
};

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', ['assets/fonts/Cairo.ttf']);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
  });

  for (final (name, locale, theme, scale) in [
    ('ar_light', 'ar', ThemePreference.light, 1.0),
    ('en_dark', 'en', ThemePreference.dark, 1.0),
    ('ar_200', 'ar', ThemePreference.light, 2.0),
  ]) {
    for (final MapEntry(key: moment, value: now) in _moments.entries) {
      testWidgets('$name $moment', (tester) async {
        tester.view.physicalSize = const Size(780, 1300);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final cairo = realCityCatalog().cities.firstWhere(
          (c) => c.nameEn == 'Cairo',
        );
        await pumpApp(
          tester,
          FakeBackend(),
          locale: locale,
          settings: AppSettings(theme: theme),
          features: const FeatureFlags(prayer: true, ramadanMode: true),
          prayer: PrayerFixture(
            now: now,
            saved: PrayerPreferences().withLocation(cairo.toLocation(locale)),
          ).services,
          prayerLog: InMemoryPrayerLog(),
        );
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/screens/home_ramadan/${name}_$moment.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
