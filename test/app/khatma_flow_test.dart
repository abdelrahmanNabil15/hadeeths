import 'package:flutter/material.dart';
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
    await tester.tap(find.text('Continue reading'));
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
    expect(find.textContaining('You reached p. 2'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(SuraReaderPage), findsNothing);
    expect(barThere(tester), isTrue);
    await tester.tap(section('Home'));
    await tester.pumpAndSettle();
    expect(find.text("Today's wird is done"), findsOneWidget);
  });

  testWidgets('focus hides the title bar too, and turning pages still works', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Read without buttons'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    await turnPage(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Show the buttons'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(barThere(tester), isFalse);
  });

  testWidgets('verse by verse has the navigation bar, not the khatma', (
    tester,
  ) async {
    await start();
    await open(tester);
    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Verse by verse'));
    await tester.pumpAndSettle();
    expect(find.byType(KhatmaReaderBar), findsNothing);
    expect(barThere(tester), isTrue);
  });
}
