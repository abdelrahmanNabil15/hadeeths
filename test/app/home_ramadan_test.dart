import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/home/presentation/widgets/rolling_clock.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

/// 12 Ramadan 1448 in Cairo is 19 February 2027 (UTC+2).
DateTime _cairo(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2027, 2, day, hour - 2, minute);

Future<PrayerFixture> _open(
  WidgetTester tester,
  DateTime now, {
  String locale = 'ar',
  bool on = true,
  double textScale = 1,
  int adjustment = 0,
  ThemePreference theme = ThemePreference.light,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  final fixture = PrayerFixture(
    now: now,
    saved: PrayerPreferences()
        .withLocation(cairo.toLocation(locale))
        .withHijri(HijriSettings(adjustmentDays: adjustment)),
  );
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    settings: AppSettings(theme: theme),
    features: FeatureFlags(prayer: true, ramadanMode: on),
    prayer: fixture.services,
    prayerLog: InMemoryPrayerLog(),
  );
  return fixture;
}

String? _clock(WidgetTester tester) {
  final found = find.byType(RollingClock);
  return found.evaluate().isEmpty
      ? null
      : tester.widget<RollingClock>(found).text;
}

void main() {
  testWidgets('while fasting it counts to Maghrib, in Latin digits', (
    tester,
  ) async {
    await _open(tester, _cairo(19, 13));
    expect(find.text('الإفطار بعد'), findsOneWidget);
    expect(_clock(tester), matches(RegExp(r'^4:\d\d:\d\d$')));
    expect(find.textContaining(RegExp(r'^المغرب 5:\d\d م$')), findsOneWidget);
    // The next prayer is not lost.
    expect(find.textContaining(RegExp(r'^العصر 3:\d\d م · ')), findsOneWidget);
  });

  testWidgets('each second changes the clock', (tester) async {
    final fixture = await _open(tester, _cairo(19, 13));
    final before = _clock(tester);
    fixture.clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(_clock(tester), isNot(before));
  });

  testWidgets('it moves to iftar, then to suhoor, on its own', (tester) async {
    final fixture = await _open(tester, _cairo(19, 17, 40), locale: 'en');
    expect(find.text('Iftar in'), findsOneWidget);
    // Maghrib is the next prayer itself: no second line for it.
    expect(find.textContaining(' · '), findsNothing);

    fixture.clock.advance(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Time for iftar'), findsOneWidget);
    expect(_clock(tester), isNull);

    fixture.clock.advance(const Duration(minutes: 25));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('Suhoor ends in'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Fajr 5:\d\d AM$')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Isha .+ · in ')), findsOneWidget);
  });

  testWidgets('the clock leaves before "time for iftar" comes', (tester) async {
    final fixture = await _open(tester, _cairo(19, 17, 40), locale: 'en');
    double shown(String text) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    fixture.clock.advance(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    // Never both at once.
    for (var ms = 0; ms < 400; ms += 40) {
      if (find.text('Iftar in').evaluate().isNotEmpty) {
        expect(shown('Iftar in') * shown('Time for iftar'), 0);
      }
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    expect(find.text('Iftar in'), findsNothing);
    expect(shown('Time for iftar'), 1);
  });

  testWidgets('with reduced motion it changes at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final fixture = await _open(tester, _cairo(19, 17, 40), locale: 'en');
    fixture.clock.advance(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(find.text('Iftar in'), findsNothing);
    expect(find.text('Time for iftar'), findsOneWidget);
  });

  testWidgets('a screen reader hears it in words, to the minute', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester, _cairo(19, 13), locale: 'en');
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'^Iftar in 4 hours and \d+ minutes, Maghrib 5:\d\d PM, Asr 3:\d\d PM · in ',
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('outside Ramadan, and with the mode off, nothing changes', (
    tester,
  ) async {
    await _open(tester, _cairo(1, 13));
    expect(_clock(tester), isNull);
    expect(find.text('العصر'), findsNWidgets(2));
    await _open(tester, _cairo(19, 13), on: false);
    expect(_clock(tester), isNull);
    expect(find.text('العصر'), findsNWidgets(2));
  });

  testWidgets('the Hijri correction moves the first day', (tester) async {
    await _open(tester, _cairo(7, 13));
    expect(_clock(tester), isNull);
    await _open(tester, _cairo(7, 13), adjustment: 1);
    expect(_clock(tester), isNotNull);
  });

  for (final locale in ['ar', 'en']) {
    for (final theme in [ThemePreference.light, ThemePreference.dark]) {
      testWidgets('200% text fits: $locale ${theme.name}', (tester) async {
        for (final now in [_cairo(19, 13), _cairo(19, 18, 0), _cairo(19, 22)]) {
          await _open(tester, now, locale: locale, theme: theme, textScale: 2);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
