import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_list_page.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_page.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_home_entry.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/time_support.dart';

void main() {
  test('the report of Anas is worded as in Sunan al-Darimi 3517', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(
      l10n.khatmaAnas,
      endsWith(
        'كَانَ أَنَسٌ إِذَا خَتَمَ الْقُرْآنَ جَمَعَ وَلَدَهُ وَأَهْلَ بَيْتِهِ فَدَعَا لَهُمْ',
      ),
    );
    // Named as the Companion's own act, not as the Prophet's words.
    expect(l10n.khatmaAnasSource, contains('موقوفًا على أنس'));
  });

  late UserDatabase database;
  late SqliteKhatmaRepository repository;
  late FakeClock clock;
  late List<int> opened;
  // The tenth day of Ramadan 1448.
  final today = DayKey(2027, 2, 17);
  final season = (start: DayKey(2027, 2, 8), end: DayKey(2027, 3, 9));

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2027, 2, 17, 12));
    repository = SqliteKhatmaRepository(database.db, clock: clock);
    opened = [];
  });
  tearDown(() => database.close());

  Future<void> show(
    WidgetTester tester, {
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    int? lastPage = 77,
    bool ramadan = true,
  }) async {
    tester.view.physicalSize = const Size(780, 1600);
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
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              KhatmaHomeEntry(
                repository: repository,
                clock: clock,
                seasonOf: (_) async => ramadan ? season : null,
                lastReadPage: () async => lastPage,
                onRead: opened.add,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<String> add(
    String? name, {
    int start = -9,
    int days = 30,
    int read = 0,
    DayKey? on,
  }) async {
    await repository.create([
      KhatmaDraft(
        name: name,
        template: KhatmaTemplate.days,
        startDay: today.addDays(start),
        endDay: today.addDays(start + days - 1),
        byPrayer: true,
      ),
    ], today);
    final id = (await repository.load()).firstWhere((k) => k.name == name).id;
    if (read > 0) await repository.reached(id, read, on ?? today);
    return id;
  }

  Future<void> choose(WidgetTester tester, String option) async {
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  group('starting one', () {
    testWidgets('from Home: name, Ramadan plan, and its page opens', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.text('Start a khatma'));
      await tester.pumpAndSettle();
      // Ten days of Ramadan have gone by the sample season, thirty days long.
      expect(find.text('21'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'For my mother');
      await tester.tap(find.byTooltip('Start a khatma'));
      await tester.pumpAndSettle();
      expect(find.byType(KhatmaPage), findsOneWidget);
      expect(find.text('For my mother'), findsWidgets);
      final k = (await repository.load()).single;
      expect(k.name, 'For my mother');
      expect(k.startDay, season.start);
      expect(k.endDay, season.end);
    });

    testWidgets('a suggestion fills the name; blank uses a default', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.text('Start a khatma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Family khatma'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Family khatma',
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.byTooltip('Start a khatma'));
      await tester.pumpAndSettle();
      expect((await repository.load()).single.name, isNull);
      expect(find.text('Ramadan khatma'), findsWidgets);
    });

    testWidgets('twice in Ramadan makes two halves', (tester) async {
      await show(tester);
      await tester.tap(find.text('Start a khatma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Twice in Ramadan'));
      await tester.pumpAndSettle();
      expect(find.text('41'), findsOneWidget);
      expect(find.text('Where I stopped'), findsNothing);
      await tester.tap(find.byTooltip('Start a khatma'));
      await tester.pumpAndSettle();
      final all = await repository.load();
      expect(all.map((k) => k.name), [
        'Ramadan khatma · 1',
        'Ramadan khatma · 2',
      ]);
      expect(all.first.isActive, isTrue);
      expect(all.last.startDay, all.first.endDay.addDays(1));
      expect(all.last.endDay, season.end);
    });

    testWidgets('another length, from where the user stopped', (tester) async {
      await show(tester);
      await tester.tap(find.text('Start a khatma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('60 days'));
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget); // 604 / 60
      await tester.dragUntilVisible(
        find.text('Where I stopped'),
        find.byType(ListView).last,
        const Offset(0, -80),
      );
      await tester.ensureVisible(find.text('Where I stopped'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Where I stopped'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start a khatma'));
      await tester.pumpAndSettle();
      final k = (await repository.load()).single;
      expect(k.pages, hasLength(76));
      expect(k.startDay, today);
      expect(k.endDay, today.addDays(59));
    });

    testWidgets('without a known Ramadan only a length is asked', (
      tester,
    ) async {
      await show(tester, ramadan: false, lastPage: null);
      await tester.tap(find.text('Start a khatma'));
      await tester.pumpAndSettle();
      expect(find.text('Ramadan'), findsNothing);
      expect(find.text('30 days'), findsOneWidget);
    });

    testWidgets('a refusal is said inside the form', (tester) async {
      for (var i = 0; i < 4; i++) {
        await add('$i', start: 30);
      }
      await show(tester);
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();
      await choose(tester, 'New khatma');
      await tester.tap(find.text('Twice in Ramadan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start a khatma'));
      await tester.pumpAndSettle();
      expect(find.textContaining('5 khatmas going'), findsOneWidget);
      expect(await repository.load(), hasLength(4));
    });
  });

  group('the active one', () {
    testWidgets('Home shows the wird and opens the mushaf at the next page', (
      tester,
    ) async {
      await add('Mine', read: 8);
      await show(tester);
      expect(find.text('21 pages left today'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('8 of 29')), findsOneWidget);
      await tester.tap(find.text('Continue'));
      expect(opened, [9]);
    });

    testWidgets('its page shows how far it is', (tester) async {
      await add('Mine', read: 222);
      await show(tester);
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      expect(find.text('36%'), findsOneWidget);
      expect(find.text('11 of 30 juz'), findsOneWidget);
      expect(find.text("Today's wird is done"), findsOneWidget);
      await tester.tap(find.text('Continue · p. 223'));
      expect(opened, [223]);
    });

    testWidgets('missed days: extending moves the end, and it is settled', (
      tester,
    ) async {
      final id = await add('Mine', read: 21, on: today.addDays(-9));
      await show(tester);
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      expect(find.text('You missed 8 days'), findsOneWidget);
      await tester.tap(find.text('Adjust your wird?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Extend by 7 days'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final k = (await repository.load()).single;
      expect(k.id, id);
      expect(k.endDay, today.addDays(27)); // 583 pages at 21 a day
      expect(find.text('Adjust your wird?'), findsNothing);
    });

    testWidgets('rename, and "I am at page" takes 1 to 604 only', (
      tester,
    ) async {
      await add('Mine');
      await show(tester);
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      await choose(tester, 'Rename');
      await tester.enterText(find.byType(TextField), 'Ours');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await repository.load()).single.name, 'Ours');
      await choose(tester, 'I am at page…');
      await tester.enterText(find.byType(TextField), '700');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a number from 1 to 604'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '٤٢');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await repository.load()).single.pages, hasLength(42));
    });

    testWidgets('deleting asks first, then goes back Home', (tester) async {
      await add('Mine');
      await show(tester);
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      await choose(tester, 'Delete khatma');
      expect(find.text('Delete “Mine”?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await repository.load(), hasLength(1));
      await choose(tester, 'Delete khatma');
      await tester.tap(find.text('Delete khatma'));
      await tester.pumpAndSettle();
      expect(await repository.load(), isEmpty);
      expect(find.text('Start a khatma'), findsOneWidget);
    });

    testWidgets('the last page shows the finished flower', (tester) async {
      await add('Mine', read: 600);
      await show(tester);
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      await choose(tester, 'I am at page…');
      await tester.enterText(find.byType(TextField), '604');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Khatma complete'), findsOneWidget);
      expect(find.textContaining('In 10 days'), findsOneWidget);
      expect(find.textContaining('When Anas completed'), findsOneWidget);
      expect(find.textContaining('Al-Darimi (3517)'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -700));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('Start a khatma'), findsOneWidget);
    });
  });

  testWidgets('the list separates the active, the others and the completed', (
    tester,
  ) async {
    await add('Done', read: 604);
    await add('Other', start: 5);
    await add('Mine');
    await show(tester);
    await tester.tap(find.text('Mine'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other khatmas'));
    await tester.pumpAndSettle();
    expect(find.byType(KhatmaListPage), findsOneWidget);
    expect(find.text('Starts in 5 days'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        final name = '$locale ${dark ? 'dark' : 'light'} x$scale';

        testWidgets('everything lays out ($name)', (tester) async {
          Future<void> through(Finder list) async {
            for (var i = 0; i < 6; i++) {
              await tester.drag(list, const Offset(0, -300));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
          }

          await show(tester, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byType(KhatmaRose));
          await tester.pumpAndSettle();
          await through(find.byType(ListView).last);

          await tester.pumpWidget(const SizedBox());
          await add('Other', start: 5);
          await add('A long name for a khatma, forty letters', read: 30);
          await repository.reached(
            (await repository.load()).first.id,
            30,
            today.addDays(-5),
          );
          await show(tester, locale: locale, dark: dark, scale: scale);
          await tester.tap(find.byType(KhatmaCard));
          await tester.pumpAndSettle();
          expect(find.byType(KhatmaPage), findsOneWidget);
          await through(find.byType(ListView).last);
        });
      }
    }
  }
}
