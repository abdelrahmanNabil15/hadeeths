import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_entry.dart';
import 'package:mynewapp/features/home/presentation/widgets/ramadan_lights.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../support/fake_backend.dart';
import '../support/greeting_fakes.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

/// Ramadan 1448 is 8 February to 8 March 2027; the decor runs from 29 January to 11 March.
DateTime _cairo(int month, int day, [int hour = 13, int minute = 0]) =>
    DateTime.utc(2027, month, day, hour - 2, minute);

Future<PrayerFixture> _open(
  WidgetTester tester,
  DateTime now, {
  bool on = true,
  bool lights = true,
  double textScale = 1,
  String locale = 'en',
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  final fixture = PrayerFixture(
    now: now,
    saved: PrayerPreferences().withLocation(cairo.toLocation(locale)),
  );
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    settings: AppSettings(ramadanLights: lights),
    features: FeatureFlags(prayer: true, ramadanMode: on, shareCards: true),
    prayer: fixture.services,
    prayerLog: InMemoryPrayerLog(),
    greetingStore: FakeGreetingStore(),
    imageSharer: FakeImageSharer(),
  );
  return fixture;
}

final _lights = find.byType(RamadanLights);

void main() {
  // The real letters: the test font is twice as wide.
  setUpAll(() async {
    final cairo = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await cairo.load();
  });

  testWidgets('Home is decorated from ten days before Ramadan to after Eid', (
    tester,
  ) async {
    for (final (now, shown) in [
      (_cairo(1, 28), false),
      (_cairo(1, 29), true),
      (_cairo(2, 19), true),
      (_cairo(3, 11), true),
      (_cairo(3, 12), false),
    ]) {
      await _open(tester, now);
      expect(_lights, shown ? findsOneWidget : findsNothing, reason: '$now');
      expect(
        find.byType(GreetingHomeEntry),
        shown ? findsOneWidget : findsNothing,
        reason: '$now',
      );
    }
  });

  testWidgets('not with the feature off, nor when switched off in Settings', (
    tester,
  ) async {
    await _open(tester, _cairo(2, 19), on: false);
    expect(_lights, findsNothing);
    await _open(tester, _cairo(2, 19), lights: false);
    expect(_lights, findsNothing);
    // The cards stay; only the lights go.
    expect(find.byType(GreetingHomeEntry), findsOneWidget);
  });

  testWidgets('the switch is in Settings, and takes the lights down', (
    tester,
  ) async {
    await _open(tester, _cairo(2, 19));
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder tab(String name) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(name),
    );
    await tap(tab('More'));
    await tap(find.text('Settings'));
    await tap(find.text('Ramadan decorations'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tab('Home'));
    expect(_lights, findsNothing);
  });

  testWidgets('the greeting cards open over the navigation bar', (
    tester,
  ) async {
    await _open(tester, _cairo(2, 19));
    await tester.tap(find.byType(GreetingHomeEntry));
    await tester.pumpAndSettle();
    expect(find.text('Greeting cards'), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('Share').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  testWidgets('dark from Maghrib to sunrise', (tester) async {
    for (final (hour, lit) in [
      (4, true),
      (13, false),
      (17, false),
      (20, true),
    ]) {
      await _open(tester, _cairo(2, 19, hour));
      expect(tester.widget<RamadanLights>(_lights).lit, lit, reason: '$hour');
    }
  });

  testWidgets('it comes to rest, and a breeze stirs it again', (tester) async {
    await _open(tester, _cairo(2, 19));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pump(const Duration(seconds: 12));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a lantern takes a tap and a drag; the headline stays clear', (
    tester,
  ) async {
    await _open(tester, _cairo(2, 19));
    final lantern = find
        .descendant(of: _lights, matching: find.byType(GestureDetector))
        .first;
    await tester.tap(lantern);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    await tester.drag(lantern, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The small ones hang above the headline, the large one beside it.
    final date = tester.getRect(find.text('Friday, 12 Ramadan 1448 AH'));
    final hooks = find.descendant(
      of: _lights,
      matching: find.byType(GestureDetector),
    );
    for (final i in [1, 2]) {
      expect(tester.getRect(hooks.at(i)).bottom, lessThanOrEqualTo(date.top));
    }
    for (final text in ['Friday, 12 Ramadan 1448 AH', 'Cairo', 'Iftar in']) {
      expect(
        tester.getRect(hooks.first).overlaps(tester.getRect(find.text(text))),
        isFalse,
        reason: text,
      );
    }
  });

  testWidgets('no motion at all when animations are removed', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester, _cairo(2, 19, 21));
    await tester.pump(const Duration(seconds: 12));
    await tester.tap(
      find
          .descendant(of: _lights, matching: find.byType(GestureDetector))
          .first,
    );
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('the large lantern hangs only where the date leaves it room', (
    tester,
  ) async {
    for (final (locale, scale, lanterns) in [
      ('ar', 1.0, 3),
      ('en', 1.0, 3),
      ('ar', 1.3, 3),
      ('en', 1.45, 2),
      ('ar', 2.0, 2),
      ('en', 2.0, 2),
    ]) {
      await _open(tester, _cairo(2, 19), textScale: scale, locale: locale);
      expect(
        find.descendant(of: _lights, matching: find.byType(GestureDetector)),
        findsNWidgets(lanterns),
        reason: '$locale $scale',
      );
      expect(tester.takeException(), isNull);
    }
  });
}
