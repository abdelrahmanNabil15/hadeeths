// Renders Home at six moments of Ramadan for visual review (not part of the normal test run).
//
//   flutter test test_screens/home_ramadan_test.dart
//
// Images land in `build/screens/home_ramadan/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/pages/greeting_studio_page.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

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

Future<void> _save(WidgetTester tester, String name) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/screens/home_ramadan/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

class _Store implements GreetingStore {
  @override
  GreetingChoice load() => const GreetingChoice(from: 'أحمد');
  @override
  Future<void> save(GreetingChoice choice) async {}
  @override
  Future<void> clear() async {}
}

class _Sharer implements ImageSharer {
  @override
  Future<void> shareText(String text) async {}

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async {}
}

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
    ('ar_130', 'ar', ThemePreference.light, 1.3),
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
          features: const FeatureFlags(
            prayer: true,
            ramadanMode: true,
            shareCards: true,
          ),
          greetingStore: _Store(),
          imageSharer: _Sharer(),
          prayer: PrayerFixture(
            now: now,
            saved: PrayerPreferences().withLocation(cairo.toLocation(locale)),
          ).services,
          prayerLog: InMemoryPrayerLog(),
        );
        await _save(tester, '${name}_$moment');
        if (moment != 'night') return;
        await tester.drag(find.byType(ListView).first, const Offset(0, -330));
        await tester.pumpAndSettle();
        await _save(tester, '${name}_entry');
      });
    }
  }

  for (final (name, locale, scale, height) in [
    ('studio_ar', 'ar', 1.0, 1688.0),
    ('studio_en', 'en', 1.0, 1688.0),
    ('studio_200', 'ar', 2.0, 1300.0),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = Size(780, height);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: GreetingStudioPage(store: _Store(), sharer: _Sharer()),
        ),
      );
      await tester.pumpAndSettle();
      await _save(tester, '${name}_1');
      if (scale == 1) {
        await tester.drag(
          find.byType(PageView),
          Offset(locale == 'ar' ? 250 : -250, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(locale == 'ar' ? 'منشور' : 'Post'));
        await tester.pumpAndSettle();
      } else {
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await tester.pumpAndSettle();
      }
      await _save(tester, '${name}_2');
    });
  }
}
