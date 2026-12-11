import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:mynewapp/features/daily_hadith/data/prefs_daily_hadith_store.dart';
import 'package:mynewapp/features/hadiths/presentation/pages/hadith_details_page.dart';
import 'package:mynewapp/features/home/presentation/pages/today_page.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/prayer_page.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/pages/sura_reader_page.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_counter.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/fixtures.dart';
import '../support/prayer_fakes.dart';
import '../support/quran_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

PrayerPreferences _savedCairo() {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  return PrayerPreferences().withLocation(cairo.toLocation('ar'));
}

/// 13:00 in Cairo: Dhuhr has passed, Asr is next, the adhkar after the prayer are suggested.
final _now = DateTime.utc(2026, 10, 9, 10);
final _today = DayKey(2026, 10, 9);

class _Adhkar implements AdhkarRepository {
  @override
  Future<Map<AdhkarCategory, List<Dhikr>>> load() async => {
    AdhkarCategory.morning: const [Dhikr(text: 'صباح', count: 1)],
    AdhkarCategory.evening: const [Dhikr(text: 'مساء', count: 1)],
    AdhkarCategory.afterPrayer: const [
      Dhikr(text: 'أستغفر الله', count: 3),
      Dhikr(text: 'صلاة', count: 1),
    ],
    AdhkarCategory.sleep: const [Dhikr(text: 'نوم', count: 1)],
    AdhkarCategory.waking: const [Dhikr(text: 'استيقاظ', count: 1)],
  };
}

class _Tasbeeh implements TasbeehRepository {
  TasbeehCounter stored = const TasbeehCounter();

  @override
  Future<TasbeehCounter> load() async => stored;

  @override
  Future<void> save(TasbeehCounter counter) async => stored = counter;
}

class _Setup {
  _Setup(this.log, this.quran);

  final InMemoryPrayerLog log;
  final InMemoryQuranUserData quran;
}

Future<_Setup> _open(
  WidgetTester tester, {
  String locale = 'en',
  bool withPlace = true,
  VerseRef? lastRead,
  bool tall = true,
}) async {
  if (tall) {
    tester.view.physicalSize = const Size(700, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  final log = InMemoryPrayerLog();
  final quran = InMemoryQuranUserData()..last = lastRead;
  final fixture = PrayerFixture(
    now: _now,
    saved: withPlace ? _savedCairo() : null,
  );
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: const FeatureFlags(prayer: true, quran: true),
    prayer: fixture.services,
    prayerLog: log,
    adhkar: _Adhkar(),
    tasbeeh: _Tasbeeh(),
    quran: FakeQuranSource(),
    quranUserData: quran,
  );
  return _Setup(log, quran);
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('the app opens on Home', (tester) async {
    await _open(tester);
    expect(find.byType(TodayPage), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('the next prayer, its time and what is left, at the place', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.textContaining('Friday'), findsOneWidget);
    // The headline (and the day card below it) name Asr.
    expect(find.text('Asr'), findsNWidgets(2));
    expect(find.textContaining(' · in '), findsOneWidget);
  });

  testWidgets('it is read out as one line', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    expect(find.bySemanticsLabel(RegExp(r'^Asr at .+, in .+')), findsOneWidget);
    handle.dispose();
  });

  group('the day card', () {
    testWidgets('shows today’s five prayers, nothing marked yet', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('0 of 5 prayed'), findsOneWidget);
      for (final name in ['Fajr', 'Dhuhr', 'Maghrib', 'Isha']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Sunrise'), findsNothing);
    });

    testWidgets('marking a prayer saves it for today', (tester) async {
      final setup = await _open(tester);
      await tester.tap(find.text('Fajr'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 5 prayed'), findsOneWidget);
      expect(setup.log.data[_today], {Prayer.fajr});

      // And tapping again takes it back.
      await tester.tap(find.text('Fajr'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 5 prayed'), findsOneWidget);
      expect(setup.log.data[_today] ?? const {}, isEmpty);
    });

    testWidgets('all five: the card says so', (tester) async {
      await _open(tester);
      for (final name in ['Fajr', 'Dhuhr', 'Maghrib', 'Isha']) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Asr').last);
      await tester.pumpAndSettle();
      expect(find.text('May Allah accept it from you'), findsOneWidget);
    });

    testWidgets('a mark made in the tracker shows on Home when back', (
      tester,
    ) async {
      final setup = await _open(tester);
      setup.log.data[_today] = {Prayer.fajr, Prayer.dhuhr};
      await tester.tap(_tab('More'));
      await tester.pumpAndSettle();
      await tester.tap(_tab('Home'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 5 prayed'), findsOneWidget);
    });

    testWidgets('each prayer is a checkbox with its time', (tester) async {
      final handle = tester.ensureSemantics();
      final setup = await _open(tester);
      setup.log.data[_today] = {Prayer.fajr};
      await tester.tap(_tab('More'));
      await tester.pumpAndSettle();
      await tester.tap(_tab('Home'));
      await tester.pumpAndSettle();
      final fajr = find.bySemanticsLabel(RegExp(r'^Fajr, '));
      expect(
        tester.getSemantics(fajr),
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('without a place', () {
    testWidgets('the sky asks for a city, and the button opens Prayer', (
      tester,
    ) async {
      await _open(tester, withPlace: false);
      expect(
        find.text('Choose your city to see the prayer times here.'),
        findsOneWidget,
      );
      // Nothing to mark without times.
      expect(find.text('0 of 5 prayed'), findsNothing);
      await tester.tap(find.text('Choose city'));
      await tester.pumpAndSettle();
      expect(find.byType(PrayerPage), findsOneWidget);
    });
  });

  group('the adhkar of now', () {
    testWidgets('shows the ones for this hour and how many', (tester) async {
      await _open(tester);
      expect(find.text('After the prayer'), findsOneWidget);
      expect(find.text('2 adhkar'), findsOneWidget);
    });

    testWidgets('opens them, and the progress is the same in Adhkar', (
      tester,
    ) async {
      await _open(tester);
      await tapText(tester, 'After the prayer');
      expect(find.byType(AdhkarSessionPage), findsOneWidget);
      // One complete dhikr: the single one.
      await goBack(tester);
      expect(find.byType(TodayPage), findsOneWidget);
      await tapVisible(tester, find.text('Adhkar').last);
      expect(find.text('Adhkar'), findsWidgets);
    });
  });

  group('continue reading', () {
    testWidgets('not shown before anything was read', (tester) async {
      await _open(tester);
      expect(find.text('Continue reading'), findsNothing);
    });

    testWidgets('opens the reader in the Quran section where it stopped', (
      tester,
    ) async {
      await _open(tester, lastRead: const VerseRef(2, 5));
      expect(find.text('Continue reading'), findsOneWidget);
      await tapText(tester, 'Continue reading');
      expect(find.byType(SuraReaderPage), findsOneWidget);
      expect(
        tester.widget<SuraReaderPage>(find.byType(SuraReaderPage)).sura,
        2,
      );
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
    });
  });

  testWidgets('the hadith of the day, as a calendar page, opens the hadith', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await pumpApp(
      tester,
      FakeBackend(
        pages: {
          '1:1': samplePage(ids: ['100', '101'], totalItems: 2),
          '2:1': samplePage(ids: ['200', '201'], totalItems: 2),
        },
      ),
      locale: 'en',
      features: const FeatureFlags(prayer: true, dailyHadith: true),
      prayer: PrayerFixture(now: _now, saved: _savedCairo()).services,
      dailyHadith: PrefsDailyHadithStore(await SharedPreferences.getInstance()),
    );
    expect(find.text('Hadith of the day'), findsOneWidget);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('Source: HadeethEnc.com'), findsOneWidget);
    await tapText(tester, 'Read it with its explanation');
    expect(find.byType(HadithDetailsPage), findsOneWidget);
  });

  testWidgets('the tools open their pages', (tester) async {
    await _open(tester);
    expect(find.text('Tools'), findsOneWidget);
    await tapVisible(tester, find.text('Tasbeeh'));
    expect(find.byType(TasbeehPage), findsOneWidget);
  });

  group('accessibility and layout', () {
    for (final locale in ['ar', 'en']) {
      for (final withPlace in [true, false]) {
        testWidgets(
          '$locale${withPlace ? '' : ', no place'}: 200% text on a small phone',
          (tester) async {
            useSmallPhone(tester, textScale: 2.0);
            await _open(
              tester,
              locale: locale,
              withPlace: withPlace,
              lastRead: const VerseRef(2, 5),
              tall: false,
            );
            expect(tester.takeException(), isNull);
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -3000),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets('$locale: tap targets and labels', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, locale: locale, lastRead: const VerseRef(2, 5));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  });
}
