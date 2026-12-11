import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

PrayerPreferences _savedCairo() {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  return PrayerPreferences().withLocation(cairo.toLocation('ar'));
}

final _now = DateTime.utc(2026, 10, 9, 10);
final _today = DayKey(2026, 10, 9);

Future<InMemoryPrayerLog> _openTracker(
  WidgetTester tester, {
  String locale = 'en',
  InMemoryPrayerLog? log,
  bool withLog = true,
  bool tall = true,
}) async {
  if (tall) {
    tester.view.physicalSize = const Size(700, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  final prayerLog = log ?? InMemoryPrayerLog();
  final fixture = PrayerFixture(now: _now, saved: _savedCairo());
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: const FeatureFlags(prayer: true),
    prayer: fixture.services,
    prayerLog: withLog ? prayerLog : null,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(locale == 'ar' ? 'المزيد' : 'More'),
    ),
  );
  await tester.pumpAndSettle();
  final tile = find.text(locale == 'ar' ? 'متابع الصلاة' : 'Prayer tracker');
  if (withLog) {
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }
  return prayerLog;
}

void main() {
  testWidgets('More offers the tracker, and it opens on today', (tester) async {
    await _openTracker(tester);
    expect(find.text('Prayer tracker'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('0 of 5 prayed'), findsOneWidget);
    for (final name in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Sunrise'), findsNothing);
  });

  testWidgets('without storage the tracker is not offered', (tester) async {
    await _openTracker(tester, withLog: false);
    expect(find.text('Prayer tracker'), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('marking a prayer shows the count and is saved', (tester) async {
    final log = await _openTracker(tester);
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5 prayed'), findsOneWidget);
    expect(log.data[_today], {Prayer.fajr});
    await tester.tap(find.text('Isha'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 5 prayed'), findsOneWidget);
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5 prayed'), findsOneWidget);
    expect(log.data[_today], {Prayer.isha});
  });

  testWidgets('another day can be chosen and marked', (tester) async {
    final log = await _openTracker(tester);
    await tester.tap(find.text('Wed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Wednesday 7 October 2026'), findsOneWidget);
    await tester.tap(find.text('Maghrib'));
    await tester.pumpAndSettle();
    expect(log.data[DayKey(2026, 10, 7)], {Prayer.maghrib});
    expect(log.data[_today], isNull);
    expect(find.text('1 of 5 prayed'), findsOneWidget);
  });

  testWidgets('what was saved earlier is shown again', (tester) async {
    final log = InMemoryPrayerLog()
      ..data[_today] = {Prayer.fajr, Prayer.dhuhr, Prayer.asr};
    await _openTracker(tester, log: log);
    expect(find.text('3 of 5 prayed'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
  });

  testWidgets('a failed save is explained and the mark is taken back', (
    tester,
  ) async {
    final log = InMemoryPrayerLog()..failWrites = StateError('disk');
    await _openTracker(tester, log: log);
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.text('0 of 5 prayed'), findsOneWidget);
  });

  testWidgets('deleting asks first, and then removes everything', (
    tester,
  ) async {
    final log = InMemoryPrayerLog()
      ..data[_today] = {Prayer.fajr}
      ..data[_today.addDays(-3)] = {Prayer.isha};
    await _openTracker(tester, log: log);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete tracker data'));
    await tester.pumpAndSettle();
    expect(find.text('Delete all tracker data?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(log.deletes, 0);
    expect(find.text('1 of 5 prayed'), findsOneWidget);

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete tracker data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(log.deletes, 1);
    expect(log.data, isEmpty);
    expect(find.text('0 of 5 prayed'), findsOneWidget);
  });

  testWidgets('Arabic: right to left, Arabic-Indic digits', (tester) async {
    final log = await _openTracker(tester, locale: 'ar');
    expect(find.text('اليوم'), findsOneWidget);
    // Today's number, in the week strip and in the month.
    expect(find.text('٩'), findsNWidgets(2));
    expect(find.textContaining('٠'), findsWidgets);
    await tester.tap(find.text('الفجر'));
    await tester.pumpAndSettle();
    expect(log.data[_today], {Prayer.fajr});
    expect(find.text('صلّيت ١ من ٥'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('اليوم'))),
      TextDirection.rtl,
    );
  });

  group('the sky and the times', () {
    testWidgets('each prayer shows its time, and the current one is named', (
      tester,
    ) async {
      // 10:00 UTC is 13:00 in Cairo: Dhuhr's time.
      await _openTracker(tester);
      expect(find.text('5:27 AM'), findsOneWidget);
      expect(find.text('12:43 PM'), findsOneWidget);
      expect(find.text('Now: Dhuhr'), findsOneWidget);
      expect(find.textContaining('28 Rabi al-Thani 1448 AH'), findsOneWidget);
    });

    testWidgets('another day shows no "now"', (tester) async {
      await _openTracker(tester);
      await tester.tap(find.text('Wed'));
      await tester.pumpAndSettle();
      expect(find.text('Now: Dhuhr'), findsNothing);
      // Wednesday's own times are shown (Fajr is the only one before noon).
      expect(find.textContaining(' AM'), findsOneWidget);
    });

    testWidgets('all five marked: "May Allah accept it"', (tester) async {
      final log = InMemoryPrayerLog()
        ..data[_today] = {
          Prayer.fajr,
          Prayer.dhuhr,
          Prayer.asr,
          Prayer.maghrib,
        };
      await _openTracker(tester, log: log);
      expect(find.text('Now: Dhuhr'), findsOneWidget);
      await tester.tap(find.text('Isha'));
      await tester.pumpAndSettle();
      expect(find.text('5 of 5 prayed'), findsOneWidget);
      expect(find.text('May Allah accept it from you'), findsOneWidget);
      expect(find.text('Now: Dhuhr'), findsNothing);
    });

    testWidgets(
      'without a saved place there are no times, and it still works',
      (tester) async {
        tester.view.physicalSize = const Size(700, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final log = InMemoryPrayerLog();
        await pumpApp(
          tester,
          FakeBackend(),
          locale: 'en',
          features: const FeatureFlags(prayer: true),
          prayer: PrayerFixture(now: _now).services,
          prayerLog: log,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Prayer tracker'));
        await tester.pumpAndSettle();
        expect(find.textContaining('AM'), findsNothing);
        expect(find.textContaining('Now:'), findsNothing);
        await tester.tap(find.text('Asr'));
        await tester.pumpAndSettle();
        expect(log.data[_today], {Prayer.asr});
      },
    );
  });

  group('the month', () {
    testWidgets('each day shows how many were prayed', (tester) async {
      final handle = tester.ensureSemantics();
      final log = InMemoryPrayerLog()
        ..data[DayKey(2026, 10, 1)] = {
          Prayer.fajr,
          Prayer.dhuhr,
          Prayer.asr,
          Prayer.maghrib,
          Prayer.isha,
        }
        ..data[DayKey(2026, 10, 2)] = {Prayer.fajr};
      await _openTracker(tester, log: log);
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('1 October, 5 of 5 prayed'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('2 October, 1 of 5 prayed')),
        isSemantics(label: '2 October, 1 of 5 prayed'),
        reason: 'outside this week: shown, not chosen',
      );
      expect(find.bySemanticsLabel(RegExp('^10 October')), findsNothing);
      handle.dispose();
    });

    testWidgets('marking a prayer shows on the month at once', (tester) async {
      final handle = tester.ensureSemantics();
      await _openTracker(tester);
      await tester.tap(find.text('Asr'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('9 October, 1 of 5 prayed'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('earlier months can be shown, but not later than this one', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final log = InMemoryPrayerLog()
        ..data[DayKey(2026, 9, 15)] = {Prayer.fajr, Prayer.isha};
      await _openTracker(tester, log: log);
      final next = find.widgetWithIcon(IconButton, Icons.chevron_right_rounded);
      expect(tester.widget<IconButton>(next).onPressed, isNull);
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOneWidget);
      expect(
        find.bySemanticsLabel('15 September, 2 of 5 prayed'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a day of this week can be chosen from the month', (
      tester,
    ) async {
      await _openTracker(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^7 October')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Wednesday 7 October 2026'), findsOneWidget);
    });

    testWidgets('in Arabic the month is right to left with Arabic digits', (
      tester,
    ) async {
      await _openTracker(tester, locale: 'ar');
      expect(find.text('أكتوبر ٢٠٢٦'), findsOneWidget);
      expect(find.byTooltip('الشهر السابق'), findsOneWidget);
    });
  });

  group('accessibility', () {
    testWidgets('a prayer is read with its time and whether it is marked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final log = InMemoryPrayerLog()..data[_today] = {Prayer.fajr};
      await _openTracker(tester, log: log);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Fajr, 5:27 AM')),
        isSemantics(
          label: 'Fajr, 5:27 AM',
          isChecked: true,
          hasCheckedState: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Asr, 4:01 PM'));
      await tester.pumpAndSettle();
      expect(log.data[_today], {Prayer.fajr, Prayer.asr});
      handle.dispose();
    });

    testWidgets('fits at 200% text in Arabic too', (tester) async {
      useSmallPhone(tester, textScale: 2);
      await _openTracker(tester, locale: 'ar', tall: false);
      expect(tester.takeException(), isNull);
    });

    for (final dark in [false, true]) {
      testWidgets('contrast holds on the sky (dark: $dark)', (tester) async {
        final handle = tester.ensureSemantics();
        useSmallPhone(tester);
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _openTracker(tester, tall: false);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }

    testWidgets('fits at 200% text on a small phone', (tester) async {
      useSmallPhone(tester, textScale: 2);
      await _openTracker(tester, tall: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap targets, labels and contrast hold', (tester) async {
      final handle = tester.ensureSemantics();
      useSmallPhone(tester);
      await _openTracker(tester, tall: false);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets(
      'a day announces its date and how many are marked, and which is chosen',
      (tester) async {
        final handle = tester.ensureSemantics();
        final log = InMemoryPrayerLog()..data[_today] = {Prayer.fajr};
        await _openTracker(tester, log: log);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Today 9, 1 of 5 prayed')),
          isSemantics(
            label: 'Today 9, 1 of 5 prayed',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });

  group('privacy', () {
    test('the tracker code has no network access', () {
      final files = [
        for (final e in Directory(
          'lib/features/tracker',
        ).listSync(recursive: true))
          if (e is File && e.path.endsWith('.dart')) e,
      ];
      expect(files.length, greaterThan(4));
      for (final file in files) {
        final text = file.readAsStringSync();
        for (final forbidden in [
          'package:dio',
          'package:http',
          'dart:io',
          'HttpClient',
          'package:share_plus',
          'package:geolocator',
        ]) {
          expect(text, isNot(contains(forbidden)), reason: file.path);
        }
      }
    });

    test('the stored rows carry no place, time or name', () {
      final repo = File(
        'lib/features/tracker/data/prayer_log_repository_impl.dart',
      ).readAsStringSync();
      expect(repo, isNot(contains('latitude')));
      expect(repo, isNot(contains('DateTime.now')));
    });
  });
}
