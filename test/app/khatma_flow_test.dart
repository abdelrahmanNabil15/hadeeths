import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/shell/glass_navigation_bar.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_home_entry.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_reader_bar.dart';
import 'package:mynewapp/features/quran/presentation/pages/sura_reader_page.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../support/fake_backend.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';

void main() {
  late UserDatabase database;
  late SqliteKhatmaRepository repository;

  setUp(() {
    database = UserDatabase.inMemory();
    repository = SqliteKhatmaRepository(database.db);
  });
  tearDown(() => database.close());

  Future<void> open(WidgetTester tester, {bool on = true}) async {
    tester.view.physicalSize = const Size(800, 1700);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      FakeBackend(),
      locale: 'en',
      features: FeatureFlags(quran: true, khatma: on),
      quran: FakeQuranSource(),
      quranUserData: InMemoryQuranUserData(),
      khatma: repository,
    );
    await tester.pumpAndSettle();
  }

  Future<void> start() {
    final today = DayKey.fromWallClock(DateTime.now());
    return repository.create([
      KhatmaDraft(
        name: 'Mine',
        template: KhatmaTemplate.days,
        startDay: today,
        endDay: today.addDays(301),
      ),
    ], today);
  }

  Finder section(String name) => find.descendant(
    of: find.byType(GlassNavigationBar),
    matching: find.text(name),
  );

  /// Whether the navigation bar can be touched where it lies.
  bool barThere(WidgetTester tester) =>
      tester.getTopLeft(find.byType(GlassNavigationBar)).dy <
      tester.view.physicalSize.height / 2 - 20;

  testWidgets('off, Home and the reader show nothing of it', (tester) async {
    await start();
    await open(tester, on: false);
    expect(find.byType(KhatmaHomeEntry), findsNothing);
    await tester.tap(section('Quran'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Al-Baqara').first);
    await tester.pumpAndSettle();
    expect(find.byType(KhatmaReaderBar), findsNothing);
    expect(barThere(tester), isTrue);
  });

  testWidgets('Home to the mushaf: pages count and Home knows', (tester) async {
    await start();
    await open(tester);
    expect(find.text("Today's wird · 0 of 2"), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsOneWidget);
    // The khatma takes the navigation bar's place.
    expect(find.text('0 of 2 · 2 pages left'), findsOneWidget);
    expect(barThere(tester), isFalse);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 · 1 page left'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(200, 0), 1500);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    // The bar says so; the page stays in front until the reader leaves it.
    expect(find.text("Today's wird is done"), findsOneWidget);
    expect(find.byType(SuraReaderPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsNothing);
    expect(barThere(tester), isTrue);
    await tester.tap(section('Home'));
    await tester.pumpAndSettle();
    expect(find.text("Today's wird is done"), findsOneWidget);
  });

  testWidgets("the khatma's own page is up to date after reading from it", (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Mine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue · p. 1'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(section('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue · p. 2'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
  });

  testWidgets('a finished khatma can still be found from Home', (tester) async {
    final today = DayKey.fromWallClock(DateTime.now());
    await start();
    await repository.reached((await repository.load()).single.id, 604, today);
    await open(tester);
    expect(find.text('Mine'), findsNothing);
    // Clear of the navigation bar.
    await Scrollable.ensureVisible(
      tester.element(find.text('Khatmas')),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khatmas'));
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the clock is light over the sky and dark once it is gone', (
    tester,
  ) async {
    await start();
    await open(tester);
    Brightness? clock() => SystemChrome.latestStyle?.statusBarIconBrightness;
    expect(clock(), Brightness.light);
    // Short enough for the sky to scroll away.
    tester.view.physicalSize = const Size(800, 500);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(clock(), Brightness.dark);
    await tester.tap(section('Quran'));
    await tester.pumpAndSettle();
    expect(clock(), Brightness.dark);
  });

  testWidgets('the keyboard stays down on return from a searched sura', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(section('Quran'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1');
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.textContaining('Al-Fatihah').first);
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('focus hides the title bar too, and turning pages still works', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Read without buttons'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    await turnPage(tester);
    expect(tester.takeException(), isNull);
    // The choice is kept for the next time.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsNothing);
    expect(barThere(tester), isTrue);
    await tester.tap(section('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    await tester.tap(find.byTooltip('Show the buttons'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(barThere(tester), isFalse);
  });

  testWidgets('a screen reader turned on while reading brings the bar back', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(barThere(tester), isFalse);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    expect(barThere(tester), isTrue);
    // The khatma stands above it, not under it.
    expect(
      tester.getBottomLeft(find.byType(KhatmaReaderBar)).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(GlassNavigationBar)).dy + 1,
      ),
    );
  });

  testWidgets('a page longer than the screen slides the khatma away', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1700, 800);
    await tester.pumpAndSettle();
    double top() => tester.getTopLeft(find.byType(KhatmaReaderBar)).dy;
    final before = top();
    await tester.drag(find.byType(PageView), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(top(), greaterThan(before + 60));
    await tester.drag(find.byType(PageView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(top(), before);
  });

  testWidgets('verse by verse has the navigation bar, not the khatma', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await chooseReadingOption(
      tester,
      lookupAppLocalizations(const Locale('en')),
      'Verse by verse',
    );
    await tester.pumpAndSettle();
    expect(find.byType(KhatmaReaderBar), findsNothing);
    expect(barThere(tester), isTrue);
  });
}
