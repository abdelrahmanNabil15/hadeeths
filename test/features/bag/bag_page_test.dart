import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/pages/bag_page.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/time_support.dart';

void main() {
  late UserDatabase database;
  late FakeClock clock;
  late SqliteBagRepository repository;
  final today = DayKey(2026, 12, 21);

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2026, 12, 21, 12));
    repository = SqliteBagRepository(database.db, clock: clock);
  });
  tearDown(() => database.close());

  Future<void> show(
    WidgetTester tester, {
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    double height = 800,
  }) async {
    tester.view.physicalSize = Size(800, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: DigitScope(digits: Digits.western, child: child!),
        ),
        home: BagPage(
          repository: repository,
          clock: clock,
          daysToRamadan: (_) async => 49,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> plan(Set<BagHabit> habits) async {
    await repository.setHabits(habits);
    await repository.toggle(today, BagHabit.wird);
  }

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        final name = '$locale ${dark ? 'dark' : 'light'} x$scale';

        testWidgets('picker lays out ($name)', (tester) async {
          await show(tester, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(find.byType(PremiumBigButton), 300);
          expect(tester.takeException(), isNull);
          expect(find.byType(PremiumBigButton), findsOneWidget);
        });

        testWidgets('daily screen lays out ($name)', (tester) async {
          await plan({BagHabit.wird, BagHabit.prayerOnTime, BagHabit.adhkar});
          await show(tester, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('starting: two habits are chosen, the button saves them', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('Start · 2 habits'), findsOneWidget);
    await tester.tap(find.byType(PremiumBigButton));
    await tester.pumpAndSettle();
    final s = await repository.load(today);
    expect(s.enabled, [BagHabit.wird, BagHabit.prayerOnTime]);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('with nothing chosen the button cannot be pressed', (
    tester,
  ) async {
    await show(tester, height: 1400);
    await tester.tap(find.text('A daily portion of the Quran'));
    await tester.tap(find.text('The five prayers'));
    await tester.pump();
    final button = tester.widget<PremiumBigButton>(
      find.byType(PremiumBigButton),
    );
    expect(button.onTap, isNull);
  });

  testWidgets('one tap ticks a habit and another takes it back', (
    tester,
  ) async {
    await repository.setHabits({BagHabit.adhkar});
    await show(tester, height: 1400);
    expect(find.text('Tap when you are done'), findsOneWidget);
    await tester.tap(find.text('Morning and evening adhkar'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect((await repository.load(today)).streak, 1);
    await tester.tap(find.text('Morning and evening adhkar'));
    await tester.pumpAndSettle();
    expect(find.text('Tap when you are done'), findsOneWidget);
  });

  testWidgets('the prayer row follows the prayer log and ignores taps', (
    tester,
  ) async {
    await repository.setHabits({BagHabit.prayerOnTime});
    for (final p in ['fajr', 'dhuhr', 'asr']) {
      database.db.execute(
        'INSERT INTO prayer_log (day, prayer) VALUES (?, ?)',
        [today.id, p],
      );
    }
    await show(tester, height: 1400);
    expect(find.text('3 of 5 so far'), findsOneWidget);
    await tester.tap(find.text('The five prayers'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 5 so far'), findsOneWidget);
    expect(database.db.select('SELECT * FROM bag_log'), isEmpty);
  });

  testWidgets('shows how full the bag is and the days to Ramadan', (
    tester,
  ) async {
    await repository.setHabits({BagHabit.wird});
    for (var i = 0; i < 15; i++) {
      await repository.toggle(today.addDays(-i), BagHabit.wird);
    }
    await show(tester, height: 1400);
    expect(find.text('The bag is 50% full'), findsOneWidget);
    expect(find.text('49 days to Ramadan'), findsOneWidget);
    expect(
      find.text('Missed a day? It is fine. What is in the bag is not lost.'),
      findsOneWidget,
    );
  });

  testWidgets('the pencil changes the habits and keeps what was ticked', (
    tester,
  ) async {
    await plan({BagHabit.wird, BagHabit.adhkar});
    await show(tester, height: 1400);
    await tester.tap(find.byTooltip('Change habits'));
    await tester.pumpAndSettle();
    expect(find.text('Save · 2 habits'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Morning and evening adhkar'),
      200,
    );
    await tester.tap(find.text('Morning and evening adhkar'));
    await tester.pump();
    await tester.tap(find.byType(PremiumBigButton));
    await tester.pumpAndSettle();
    final s = await repository.load(today);
    expect(s.enabled, [BagHabit.wird]);
    expect(s.doneToday, {BagHabit.wird});
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Arabic shows the title and Latin zero in the streak', (
    tester,
  ) async {
    await repository.setHabits({BagHabit.wird});
    await show(tester, locale: 'ar');
    expect(find.text('شنطة رمضان'), findsOneWidget);
    expect(find.text('0'), findsWidgets);
  });
}
