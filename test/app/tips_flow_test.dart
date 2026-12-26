import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/shell/glass_navigation_bar.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/tips/data/prefs_tip_store.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/greeting_fakes.dart';
import '../support/quran_fakes.dart';
import '../support/test_app.dart';

void main() {
  late UserDatabase database;
  late SqliteKhatmaRepository khatma;
  late PrefsTipStore tips;

  setUp(() async {
    database = UserDatabase.inMemory();
    khatma = SqliteKhatmaRepository(database.db);
    SharedPreferences.setMockInitialValues({});
    tips = PrefsTipStore(await SharedPreferences.getInstance());
  });
  tearDown(() => database.close());

  Future<void> rest(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1700);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      FakeBackend(),
      locale: 'en',
      features: const FeatureFlags(
        quran: true,
        quranAudio: true,
        khatma: true,
        shareCards: true,
        ramadanPrep: true,
      ),
      quran: FakeQuranSource(),
      quranUserData: InMemoryQuranUserData(),
      quranContent: FakeQuranContentRepository(),
      quranAudioPlayerFactory: FakeQuranAudioPlayer.new,
      imageSharer: const SystemImageSharer(),
      khatma: khatma,
      qada: SqliteQadaRepository(database.db),
      greetingStore: FakeGreetingStore(),
      tips: tips,
    );
    await rest(tester);
  }

  Future<void> go(WidgetTester tester, String name) async {
    await tester.tap(
      find.descendant(
        of: find.byType(GlassNavigationBar),
        matching: find.text(name),
      ),
    );
    await rest(tester);
  }

  final done = find.text('Got it');
  final next = find.text('Next');

  testWidgets('every section introduces what is new in it, once', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('what to read each day'), findsOneWidget);
    await tester.tap(done);
    await rest(tester);
    expect(done, findsNothing);

    await go(tester, 'More');
    expect(find.textContaining('the days you owe'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await rest(tester);

    await go(tester, 'Quran');
    expect(done, findsNothing);
    await tester.tap(find.textContaining('Al-Baqara').first);
    await rest(tester);
    expect(find.text('Reciters and downloads'), findsOneWidget);
    await tester.tap(next);
    await rest(tester);
    expect(find.text('Share a verse as a picture'), findsOneWidget);
    await tester.tap(done);
    await rest(tester);

    // Riwayat are off here, so theirs waits until they are on.
    expect(Tip.values.where((t) => !tips.isSeen(t)), [Tip.riwayat]);
    await go(tester, 'Home');
    await go(tester, 'More');
    expect(done, findsNothing);
    expect(next, findsNothing);
  });

  testWidgets('who already has a khatma is not told about it', (tester) async {
    final today = DayKey.fromWallClock(DateTime.now());
    await khatma.create([
      KhatmaDraft(
        name: 'Mine',
        template: KhatmaTemplate.days,
        startDay: today,
        endDay: today.addDays(29),
      ),
    ], today);
    await open(tester);
    expect(done, findsNothing);
    expect(tips.isSeen(Tip.khatma), isFalse);
  });
}
