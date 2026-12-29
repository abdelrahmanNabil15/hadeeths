import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/tips/data/prefs_tip_store.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tips/presentation/tip_host.dart';
import 'package:mynewapp/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PrefsTipStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PrefsTipStore(await SharedPreferences.getInstance());
  });

  Future<void> show(
    WidgetTester tester, {
    TipStore? memory,
    List<Tip> tips = const [Tip.qada, Tip.greetings],
    String locale = 'ar',
    bool dark = false,
    double scale = 1,
    double before = 100,
    bool still = false,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        locale: Locale(locale),
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: still,
          ),
          child: TipScope(store: memory, child: child!),
        ),
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => TipHost(
                child: ListView(
                  children: [
                    SizedBox(height: before),
                    // Listed the other way round: the order is the tips' own.
                    for (final tip in tips.reversed)
                      TipTarget(
                        tip: tip,
                        child: SizedBox(height: 60, child: Text(tip.id)),
                      ),
                    const SizedBox(height: 1500),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  testWidgets('each feature is shown in turn, and once only', (tester) async {
    await show(tester, memory: store);
    expect(find.text('قضاء الصيام'), findsOneWidget);
    expect(find.text('فهمت'), findsNothing);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('كروت التهنئة'), findsOneWidget);
    expect(find.text('تخطّي'), findsNothing);
    await tester.tap(find.text('فهمت'));
    await tester.pumpAndSettle();
    expect(find.text('كروت التهنئة'), findsNothing);
    await show(tester, memory: store);
    expect(find.text('قضاء الصيام'), findsNothing);
  });

  testWidgets('skipping answers for the rest', (tester) async {
    await show(tester, memory: store);
    await tester.tap(find.text('تخطّي'));
    await tester.pumpAndSettle();
    expect(find.text('قضاء الصيام'), findsNothing);
    expect(store.isSeen(Tip.greetings), isTrue);
  });

  testWidgets('the back button leaves the tips, not the screen', (
    tester,
  ) async {
    await show(tester, memory: store);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('قضاء الصيام'), findsNothing);
    expect(find.text('qada'), findsOneWidget);
    expect(store.isSeen(Tip.qada), isTrue);
  });

  testWidgets('a feature further down is brought into view', (tester) async {
    await show(tester, memory: store, tips: [Tip.qada], before: 700);
    expect(find.text('سجّل الأيام التي عليك، وعلّم كل يوم تصومه.'), findsOne);
    final target = tester.getRect(find.text('qada'));
    expect(target.top, greaterThan(0));
    expect(target.bottom, lessThan(640));
    expect(
      tester.getRect(find.text('فهمت')).overlaps(target),
      isFalse,
      reason: 'the note never lies on what it explains',
    );
  });

  testWidgets('it waits while the screen is being scrolled', (tester) async {
    await show(tester, memory: store, tips: [Tip.qada], before: 1200);
    final finger = await tester.startGesture(const Offset(180, 500));
    await finger.moveBy(const Offset(0, -400));
    await finger.moveBy(const Offset(0, -400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('فهمت'), findsNothing);
    await finger.up();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('فهمت'), findsOneWidget);
  });

  testWidgets('the light follows a page that still moves', (tester) async {
    await show(tester, memory: store, tips: [Tip.qada], before: 300);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.pixels + 90);
    await tester.pumpAndSettle();
    final target = tester.getRect(find.text('qada'));
    final note = tester.getRect(find.text('قضاء الصيام'));
    // The note lies a set distance under the light, which is round the feature.
    expect(note.top - target.bottom, inInclusiveRange(8, 80));
  });

  testWidgets('without a memory nothing is shown', (tester) async {
    await show(tester);
    expect(find.text('التالي'), findsNothing);
  });

  testWidgets('with animations off it is simply there', (tester) async {
    await show(tester, memory: store, still: true);
    await tester.tap(find.text('التالي'));
    await tester.pump();
    await tester.pump();
    expect(find.text('كروت التهنئة'), findsOneWidget);
  });

  for (final tip in Tip.values) {
    for (final locale in ['ar', 'en']) {
      testWidgets('${tip.id} fits in $locale, dark, 200% text', (tester) async {
        await show(
          tester,
          memory: store,
          tips: [tip],
          locale: locale,
          dark: true,
          scale: 2,
        );
        expect(tester.takeException(), isNull);
        final done = find.text(locale == 'ar' ? 'فهمت' : 'Got it');
        await tester.ensureVisible(done);
        await tester.tap(done);
        await tester.pumpAndSettle();
        expect(done, findsNothing);
        expect(store.isSeen(tip), isTrue);
      });
    }
  }

  test('"Delete all my data" forgets them', () async {
    await store.markSeen(Tip.values);
    await store.clear();
    expect(Tip.values.any(store.isSeen), isFalse);
  });
}
