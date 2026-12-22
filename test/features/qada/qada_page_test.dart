import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/presentation/pages/qada_page.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/time_support.dart';
import 'qada_cubit_test.dart' show FakeQadaReminders;

void main() {
  late UserDatabase database;
  late FakeClock clock;
  late SqliteQadaRepository repository;

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2026, 12, 21, 12));
    repository = SqliteQadaRepository(database.db, clock: clock);
  });
  tearDown(() => database.close());

  Future<void> show(
    WidgetTester tester, {
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    double height = 800,
    Digits digits = Digits.western,
    QadaReminders? reminders,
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
          child: DigitScope(digits: digits, child: child!),
        ),
        home: QadaPage(
          repository: repository,
          clock: clock,
          nextRamadanDays: (_) async => 49,
          reminders: reminders,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        final name = '$locale ${dark ? 'dark' : 'light'} x$scale';

        testWidgets('setup screen lays out ($name)', (tester) async {
          await show(tester, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          // At a large text size the button is below the fold: scroll to it.
          await tester.scrollUntilVisible(find.byType(PremiumBigButton), 300);
          expect(tester.takeException(), isNull);
          expect(find.byType(PremiumBigButton), findsOneWidget);
        });

        testWidgets('plan screen lays out ($name)', (tester) async {
          await repository.setTotal(9);
          await repository.markFasted(DayKey(2026, 12, 19));
          await show(tester, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          expect(find.byType(PremiumBigButton), findsOneWidget);
        });
      }
    }
  }

  testWidgets('saving 7 days from the setup screen shows the counter', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Save 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('7'), findsWidgets);
    expect(find.text('days'), findsWidgets);
    expect((await repository.load())!.owed, 7);
  });

  testWidgets('choosing 3 changes the button', (tester) async {
    await show(tester);
    await tester.ensureVisible(find.text('3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.text('Save 3 days'), findsOneWidget);
  });

  testWidgets('"Other" asks for a number', (tester) async {
    await show(tester);
    await tester.ensureVisible(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Save 12 days'), findsOneWidget);
  });

  testWidgets('one tap logs today, the button turns off, undo restores', (
    tester,
  ) async {
    await repository.setTotal(3);
    await show(tester);
    await tester.tap(find.text('I fasted a make-up day today'));
    await tester.pumpAndSettle();
    expect(find.text('Logged for today'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    await tester.tap(find.text('Logged by mistake? Remove a day'));
    await tester.pumpAndSettle();
    expect(find.text('I fasted a make-up day today'), findsOneWidget);
    expect((await repository.load())!.owed, 3);
  });

  testWidgets('the advice line shows the days to the next Ramadan', (
    tester,
  ) async {
    await repository.setTotal(3);
    await show(tester);
    expect(find.textContaining('49 days away'), findsOneWidget);
  });

  testWidgets('with nothing owed the advice line is gone', (tester) async {
    await repository.setTotal(1);
    await repository.markFasted(DayKey(2026, 12, 20));
    await show(tester);
    expect(find.textContaining('days away'), findsNothing);
    expect(find.text('You have made up all your days'), findsWidgets);
  });

  testWidgets('"hide this" stores zero and closes the screen', (tester) async {
    await show(tester);
    await tester.tap(find.text('I owe nothing · hide this'));
    await tester.pumpAndSettle();
    expect((await repository.load())!.hasPlan, isFalse);
  });

  testWidgets('Arabic digits follow the setting, zero stays Latin', (
    tester,
  ) async {
    await repository.setTotal(9);
    await show(tester, locale: 'ar', digits: Digits.arabicIndicDigits);
    expect(find.text('٩'), findsWidgets);
    expect(find.text('تم 0 من ٩'), findsOneWidget);
  });

  group('the reminder switch', () {
    testWidgets('is not offered without the reminder service', (tester) async {
      await repository.setTotal(3);
      await show(tester);
      expect(find.text('Remind me (optional)'), findsNothing);
    });

    testWidgets('is off by default and turns on with one tap', (tester) async {
      await repository.setTotal(3);
      final reminders = FakeQadaReminders();
      await show(tester, reminders: reminders);
      expect(find.text('Remind me (optional)'), findsOneWidget);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
      await tester.ensureVisible(find.byType(AppSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppSwitch));
      await tester.pumpAndSettle();
      // The explanation comes first; continuing asks for permission.
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(reminders.on, isTrue);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);
    });

    testWidgets('a refused permission shows the settings banner', (
      tester,
    ) async {
      await repository.setTotal(3);
      final reminders = FakeQadaReminders()
        ..next = QadaReminderOutcome.needsSettings;
      await show(tester, reminders: reminders);
      await tester.ensureVisible(find.byType(AppSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
      await tester.ensureVisible(find.text('Open settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(reminders.settingsOpened, 1);
    });

    for (final locale in ['en', 'ar']) {
      testWidgets('lays out at 200% text ($locale)', (tester) async {
        await repository.setTotal(3);
        await show(
          tester,
          locale: locale,
          scale: 2,
          reminders: FakeQadaReminders(),
        );
        await tester.scrollUntilVisible(find.byType(AppSwitch), 300);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
