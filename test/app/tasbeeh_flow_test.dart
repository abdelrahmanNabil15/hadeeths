import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/tasbeeh/domain/subha_dhikr.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_counter.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';

class _Store implements TasbeehRepository {
  _Store([this.stored = const TasbeehCounter()]);

  TasbeehCounter stored;
  Object? failSave;

  @override
  Future<TasbeehCounter> load() async => stored;

  @override
  Future<void> save(TasbeehCounter counter) async {
    if (failSave != null) throw failSave!;
    stored = counter;
  }
}

Future<_Store> _open(
  WidgetTester tester, {
  String locale = 'en',
  _Store? store,
  bool withStore = true,
  bool tall = true,
  bool open = true,
}) async {
  if (tall) {
    tester.view.physicalSize = const Size(700, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  final repository = store ?? _Store();
  final fixture = PrayerFixture(now: DateTime.utc(2026, 10, 9, 10));
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: const FeatureFlags(prayer: true),
    prayer: fixture.services,
    tasbeeh: withStore ? repository : null,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(locale == 'ar' ? 'المزيد' : 'More'),
    ),
  );
  await tester.pumpAndSettle();
  if (withStore && open) {
    await tester.tap(find.text(locale == 'ar' ? 'السبحة' : 'Tasbeeh'));
    await tester.pumpAndSettle();
  }
  return repository;
}

const _hint =
    'Tap anywhere on the screen to count. The count is kept on this phone.';

Future<void> _chooseTarget(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Target'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Finder get _circle => find.bySemanticsLabel(RegExp(r'^(Count|العدد) '));

Future<void> _tapCircle(WidgetTester tester, [int times = 1]) async {
  final center = tester.getCenter(find.byType(FittedBox).first);
  for (var i = 0; i < times; i++) {
    final gesture = await tester.startGesture(center);
    await gesture.up();
    await tester.pump();
  }
}

void main() {
  testWidgets('More offers the counter, and it opens at zero', (tester) async {
    await _open(tester);
    expect(find.text('Tasbeeh'), findsWidgets);
    expect(find.text('0'), findsOneWidget);
    expect(find.byTooltip('Target'), findsOneWidget);
  });

  testWidgets('without storage the counter is not offered', (tester) async {
    await _open(tester, withStore: false);
    expect(find.text('Tasbeeh'), findsNothing);
  });

  testWidgets('each tap counts, and the count is saved', (tester) async {
    final store = await _open(tester);
    await _tapCircle(tester, 3);
    expect(find.text('3'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(store.stored.count, 3);
  });

  testWidgets('sixty quick taps in a row lose nothing', (tester) async {
    final store = await _open(tester);
    await _tapCircle(tester, 60);
    expect(find.text('60'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(store.stored.count, 60);
  });

  testWidgets('the count comes back after the app is reopened', (tester) async {
    final store = await _open(tester);
    await _tapCircle(tester, 7);
    await tester.pumpAndSettle();
    await _open(tester, store: store);
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('a target shows the round, and says so when it is reached', (
    tester,
  ) async {
    final store = _Store(const TasbeehCounter(count: 31));
    await _open(tester, store: store);
    await _chooseTarget(tester, '33');
    expect(store.stored.target, 33);
    expect(find.text('Rounds completed: 0'), findsOneWidget);
    expect(find.text('of 33'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await _tapCircle(tester, 2);
    expect(find.text('Target reached'), findsOneWidget);
    // Reaching it is told by a tick as well as by colour.
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await _tapCircle(tester);
    expect(find.text('Rounds completed: 1'), findsOneWidget);
  });

  testWidgets('undo takes one off; it is unavailable at zero', (tester) async {
    final store = await _open(tester);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Undo last'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await _tapCircle(tester, 3);
    await tester.tap(find.byTooltip('Undo last'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(store.stored.count, 2);
  });

  testWidgets('reset asks first and keeps the target', (tester) async {
    final store = _Store(const TasbeehCounter(count: 12, target: 99));
    await _open(tester, store: store);
    await tester.tap(find.byTooltip('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Reset the counter?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(store.stored.count, 12);
    await tester.tap(find.byTooltip('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Reset'),
      ),
    );
    await tester.pumpAndSettle();
    expect(store.stored, const TasbeehCounter(target: 99));
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('a failed save is explained and counting goes on', (
    tester,
  ) async {
    final store = _Store()..failSave = StateError('disk');
    await _open(tester, store: store);
    await _tapCircle(tester, 2);
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a tap anywhere on the screen counts, even on the number', (
    tester,
  ) async {
    final store = await _open(tester);
    await tester.tap(find.text(_hint));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    await tester.tapAt(const Offset(60, 400));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(store.stored.count, 3);
  });

  testWidgets('undo and reset do not count themselves', (tester) async {
    final store = await _open(tester);
    await _tapCircle(tester, 4);
    await tester.tap(find.byTooltip('Undo last'));
    await tester.pumpAndSettle();
    expect(store.stored.count, 3);
  });

  testWidgets('the target is chosen from the menu in the title bar', (
    tester,
  ) async {
    final store = await _open(tester);
    expect(find.text('of 33'), findsNothing);
    await _chooseTarget(tester, '100');
    expect(store.stored.target, 100);
    expect(find.text('of 100'), findsOneWidget);
    await tester.tap(find.byTooltip('Target'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckedPopupMenuItem<int>>(
            find.widgetWithText(CheckedPopupMenuItem<int>, '100'),
          )
          .checked,
      isTrue,
    );
    await tester.tap(find.text('No target'));
    await tester.pumpAndSettle();
    expect(store.stored.target, isNull);
    expect(find.text('of 100'), findsNothing);
  });

  group('More', () {
    testWidgets('the counter leads the tools, above the app\'s own pages', (
      tester,
    ) async {
      await _open(tester, open: false);
      final tool = tester.getTopLeft(find.text('Tasbeeh'));
      final settings = tester.getTopLeft(find.text('Settings'));
      expect(tool.dy, lessThan(settings.dy));
      expect(find.text('Count, with or without a target'), findsOneWidget);
      expect(find.text('Your tools'), findsOneWidget);
      expect(find.text('The app'), findsOneWidget);
    });

    testWidgets('a tool is one button for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, open: false);
      final node = tester.getSemantics(find.text('Tasbeeh'));
      expect(node.label, contains('Count, with or without a target'));
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('fits at 200% text on a small phone', (tester) async {
      useSmallPhone(tester, textScale: 2);
      await _open(tester, open: false, tall: false);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tasbeeh'));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
    });
  });

  group('the dhikr under the count', () {
    testWidgets('it starts with the tasbih and turns every 33', (tester) async {
      await _open(tester, locale: 'ar');
      expect(find.text(SubhaDhikr.tasbih.arabic), findsOneWidget);
      expect(find.text('رواه مسلم (٥٩٧)'), findsOneWidget);
      await _tapCircle(tester, 33);
      await tester.pumpAndSettle();
      expect(find.text(SubhaDhikr.tahmid.arabic), findsOneWidget);
      expect(find.text(SubhaDhikr.tasbih.arabic), findsNothing);
      await _tapCircle(tester, 33);
      await tester.pumpAndSettle();
      expect(find.text(SubhaDhikr.takbir.arabic), findsOneWidget);
    });

    testWidgets('with a target of 100 the last bead is the tahleel', (
      tester,
    ) async {
      await _open(
        tester,
        store: _Store(const TasbeehCounter(count: 98, target: 100)),
      );
      expect(find.text(SubhaDhikr.takbir.arabic), findsOneWidget);
      await _tapCircle(tester);
      await tester.pumpAndSettle();
      expect(find.text(SubhaDhikr.tahleel.arabic), findsOneWidget);
      expect(find.text(SubhaDhikr.tahleel.english), findsOneWidget);
    });

    testWidgets('in English the meaning is shown under the Arabic', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(SubhaDhikr.tasbih.arabic), findsOneWidget);
      expect(find.text('How perfect Allah is'), findsOneWidget);
      expect(find.text('Sahih Muslim (597)'), findsOneWidget);
    });

    testWidgets('tapping the words counts too', (tester) async {
      final store = await _open(tester);
      await tester.tap(find.text(SubhaDhikr.tasbih.arabic));
      await tester.pumpAndSettle();
      expect(store.stored.count, 1);
    });
  });

  testWidgets('Arabic: Arabic-Indic digits, right to left', (tester) async {
    await _open(tester, locale: 'ar');
    await _tapCircle(tester, 12);
    expect(find.text('١٢'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('١٢'))),
      TextDirection.rtl,
    );
  });

  group('accessibility', () {
    testWidgets('a screen reader hears the count and can tap to count', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final store = await _open(tester);
      expect(_circle, findsOneWidget);
      expect(tester.getSemantics(_circle).label, contains('Count 0'));
      tester.semantics.tap(find.semantics.byLabel(RegExp('Count 0')));
      await tester.pumpAndSettle();
      expect(store.stored.count, 1);
      expect(find.bySemanticsLabel(RegExp('Count 1')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('fits at 200% text on a small phone, even with a large count', (
      tester,
    ) async {
      useSmallPhone(tester, textScale: 2);
      await _open(
        tester,
        store: _Store(const TasbeehCounter(count: 999999, target: 100)),
        tall: false,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap targets, labels and contrast hold', (tester) async {
      final handle = tester.ensureSemantics();
      useSmallPhone(tester);
      await _open(tester, tall: false);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('privacy and content', () {
    final files = [
      for (final e in Directory(
        'lib/features/tasbeeh',
      ).listSync(recursive: true))
        if (e is File && e.path.endsWith('.dart')) e,
    ];

    test('the counter code has no network, location or sharing access', () {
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

    test('its only words are the sourced dhikr, kept in one file', () {
      final dhikr = files.singleWhere(
        (f) => f.path.endsWith('subha_dhikr.dart'),
      );
      final text = dhikr.readAsStringSync();
      expect(text, contains('Sahih Muslim (597)'));
      expect(text, contains('Hisn al-Muslim'));
      for (final file in files.where((f) => f != dhikr)) {
        expect(
          file.readAsStringSync(),
          isNot(matches(RegExp(r'[؀-ۿ]'))),
          reason: '${file.path} contains Arabic text',
        );
      }
    });
  });
}
