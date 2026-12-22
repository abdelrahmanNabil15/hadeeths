import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_reader_bar.dart';
import 'package:mynewapp/features/quran/presentation/reader_companion.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/time_support.dart';

const _dwell = Duration(seconds: 8);

void main() {
  late UserDatabase database;
  late SqliteKhatmaRepository repository;
  late FakeClock clock;
  late ValueNotifier<int> page;
  late ValueNotifier<bool> focused;
  late List<bool> shown;
  final today = DayKey(2027, 2, 17);

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2027, 2, 17, 12));
    repository = SqliteKhatmaRepository(database.db, clock: clock);
    page = ValueNotifier(1);
    focused = ValueNotifier(false);
    shown = [];
  });
  tearDown(() => database.close());

  Future<void> start({int days = 30, int read = 0, int inDays = 0}) async {
    await repository.create([
      KhatmaDraft(
        name: 'Mine',
        template: KhatmaTemplate.days,
        startDay: today.addDays(inDays),
        endDay: today.addDays(inDays + days - 1),
        startPage: read + 1,
      ),
    ], today);
  }

  Future<int> pagesRead() async => (await repository.load())
      .firstWhere((k) => k.name == 'Mine')
      .pages
      .length;

  Future<void> show(
    WidgetTester tester, {
    String locale = 'en',
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(720, 1600);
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
          body: Center(
            child: ListenableBuilder(
              listenable: Listenable.merge([page, focused]),
              builder: (_, _) => KhatmaReaderBar(
                repository: repository,
                clock: clock,
                place: ReaderPlace(
                  page: page.value,
                  focused: focused.value,
                  setFocused: (on) => focused.value = on,
                  setShown: shown.add,
                  goTo: (p) => page.value = p,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> stay(WidgetTester tester, Duration time) async {
    await tester.pump();
    await tester.pump(time);
    await tester.pumpAndSettle();
  }

  testWidgets('a page counts after it stayed, and only once', (tester) async {
    await start();
    await show(tester);
    expect(find.text('0 of 21 · 21 pages left'), findsOneWidget);
    await stay(tester, _dwell - const Duration(seconds: 1));
    expect(await pagesRead(), 0);
    await stay(tester, const Duration(seconds: 1));
    expect(await pagesRead(), 1);
    expect(find.text('1 of 21 · 20 pages left'), findsOneWidget);
    await stay(tester, _dwell * 3);
    expect(await pagesRead(), 1);
  });

  testWidgets('pages turned quickly count with the one after them', (
    tester,
  ) async {
    await start();
    await show(tester);
    await stay(tester, const Duration(seconds: 3));
    page.value = 2;
    await stay(tester, const Duration(seconds: 3));
    page.value = 3;
    await stay(tester, _dwell);
    expect(await pagesRead(), 3);
  });

  testWidgets('reading elsewhere leaves the khatma alone', (tester) async {
    await start(read: 50);
    page.value = 293;
    await show(tester);
    expect(find.text('Your wird is at p. 51'), findsOneWidget);
    await stay(tester, _dwell * 2);
    expect(await pagesRead(), 50);
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to p. 51'));
    await tester.pumpAndSettle();
    expect(page.value, 51);
  });

  testWidgets('"I have read up to here" fills the pages before', (
    tester,
  ) async {
    await start(days: 604);
    page.value = 30;
    await show(tester);
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have read up to here'));
    await tester.pumpAndSettle();
    // Thirty pages at once is asked about, and "Cancel" marks nothing.
    expect(find.text('Reached p. 30?'), findsOneWidget);
    expect(find.textContaining('30 pages'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await pagesRead(), 0);
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have read up to here'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, add them'));
    await tester.pumpAndSettle();
    expect(await pagesRead(), 30);
    // More than the wird of one page: it is done, and said once.
    expect(find.text("Today's wird is done"), findsWidgets);
    await tester.tap(find.text('Keep reading'));
    await tester.pumpAndSettle();
    page.value = 31;
    await stay(tester, _dwell);
    expect(await pagesRead(), 31);
    expect(find.text('Keep reading'), findsNothing);
  });

  testWidgets('ending the khatma in one jump says it cannot be undone', (
    tester,
  ) async {
    await start();
    page.value = 604;
    await show(tester);
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have read up to here'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cannot be undone'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await pagesRead(), 0);
  });

  testWidgets('a short way ahead is marked without asking', (tester) async {
    await start();
    page.value = 20;
    await show(tester);
    await tester.tap(find.byTooltip('Khatma options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have read up to here'));
    await tester.pumpAndSettle();
    expect(find.text('Reached p. 20?'), findsNothing);
    expect(await pagesRead(), 20);
  });

  testWidgets('nothing counts while the app is in the background', (
    tester,
  ) async {
    await start();
    await show(tester);
    await tester.pump(const Duration(seconds: 2));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(_dwell * 2);
    expect(await pagesRead(), 0);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await stay(tester, _dwell);
    expect(await pagesRead(), 1);
  });

  testWidgets('the last page opens the finished flower, over the mushaf', (
    tester,
  ) async {
    await start(read: 603);
    page.value = 604;
    await show(tester);
    await stay(tester, _dwell);
    expect(find.text('Khatma complete'), findsOneWidget);
    expect(shown.last, isFalse);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(KhatmaReaderBar), findsOneWidget);
    expect(find.text('Mine'), findsNothing);
  });

  testWidgets('the eye leaves one button, which brings the bar back', (
    tester,
  ) async {
    await start();
    await show(tester);
    expect(shown.last, isTrue);
    await tester.tap(find.byTooltip('Read without buttons'));
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsNothing);
    await tester.tap(find.byTooltip('Show the buttons'));
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsOneWidget);
  });

  testWidgets('no khatma, or one that has not started, shows nothing', (
    tester,
  ) async {
    await start(inDays: 5);
    await show(tester);
    await stay(tester, _dwell);
    expect(shown.last, isFalse);
    expect(find.text('Mine'), findsNothing);
    expect(await pagesRead(), 0);
  });

  for (final (locale, dark) in [('ar', false), ('en', true)]) {
    testWidgets('lays out at 200% text ($locale)', (tester) async {
      await start();
      await show(tester, locale: locale, dark: dark, scale: 2);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(KhatmaReaderBar)).height, 62);
    });
  }
}
