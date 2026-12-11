import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';

class _Adhkar implements AdhkarRepository {
  _Adhkar();

  final Map<AdhkarCategory, List<Dhikr>> adhkar = _sample;
  Object? fail;

  @override
  Future<Map<AdhkarCategory, List<Dhikr>>> load() async {
    if (fail != null) throw fail!;
    return adhkar;
  }
}

const _first = Dhikr(
  text: 'سُبْحَانَ اللَّهِ',
  count: 3,
  note: 'يقال قبل النوم',
  translation: 'How perfect Allah is',
  virtue: 'فضل الذكر',
  virtueEn: 'Its virtue',
  reference: 'مسلم',
  referenceEn: 'Muslim',
);
const _second = Dhikr(text: 'الْحَمْدُ لِلَّهِ', count: 1);

const _sample = {
  AdhkarCategory.morning: [Dhikr(text: 'صباح', count: 1)],
  AdhkarCategory.evening: [Dhikr(text: 'مساء', count: 1)],
  AdhkarCategory.afterPrayer: [Dhikr(text: 'صلاة', count: 1)],
  AdhkarCategory.sleep: [_first, _second],
  AdhkarCategory.waking: [Dhikr(text: 'استيقاظ', count: 1)],
};

/// Opens More, then the adhkar, then (with [category]) that category's session.
Future<_Adhkar> _open(
  WidgetTester tester, {
  String locale = 'en',
  _Adhkar? adhkar,
  bool withAdhkar = true,
  bool open = true,
  String? category,
  bool tall = true,
}) async {
  if (tall) {
    tester.view.physicalSize = const Size(700, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  final repository = adhkar ?? _Adhkar();
  final fixture = PrayerFixture(now: DateTime.utc(2026, 10, 9, 10));
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: const FeatureFlags(prayer: true),
    prayer: fixture.services,
    adhkar: withAdhkar ? repository : null,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(locale == 'ar' ? 'المزيد' : 'More'),
    ),
  );
  await tester.pumpAndSettle();
  if (withAdhkar && open) {
    await tapVisible(tester, find.text(locale == 'ar' ? 'الأذكار' : 'Adhkar'));
    await tester.pumpAndSettle();
    if (category != null) {
      await tapVisible(tester, find.text(category).last);
      await tester.pumpAndSettle();
    }
  }
  return repository;
}

Finder get _counter => find.bySemanticsLabel(RegExp(r'^(Said|التكرار) '));

Future<void> _count(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(_counter);
    await tester.pump();
  }
}

/// Lets the finished dhikr's pause run out and the next one slide in.
Future<void> _waitForNext(WidgetTester tester) async {
  await tester.pump(AppMotion.emphasis * 2);
  await tester.pumpAndSettle();
}

void main() {
  group('More', () {
    testWidgets('the adhkar lead the tools', (tester) async {
      await _open(tester, open: false);
      expect(find.text('Adhkar'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Adhkar')).dy,
        lessThan(tester.getTopLeft(find.text('Settings')).dy),
      );
    });

    testWidgets('without the data they are not offered', (tester) async {
      await _open(tester, withAdhkar: false);
      expect(find.text('Adhkar'), findsNothing);
    });
  });

  group('the adhkar page', () {
    testWidgets('shows the adhkar for now, every category and the source', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Right now'), findsOneWidget);
      expect(find.text('All adhkar'), findsOneWidget);
      for (final title in [
        'Morning adhkar',
        'Evening adhkar',
        'After the prayer',
        'Before sleeping',
        'On waking',
      ]) {
        expect(find.text(title), findsWidgets);
      }
      expect(find.text('Start'), findsOneWidget);
      expect(find.textContaining('Hisn al-Muslim'), findsOneWidget);
    });

    testWidgets('when they cannot be read it says so and tries again', (
      tester,
    ) async {
      final adhkar = _Adhkar()..fail = StateError('broken');
      await _open(tester, adhkar: adhkar);
      expect(find.text('The adhkar could not be opened.'), findsOneWidget);
      adhkar.fail = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('All adhkar'), findsOneWidget);
    });

    testWidgets('progress shows on the tile when coming back', (tester) async {
      await _open(tester, category: 'Before sleeping');
      expect(find.text('0 of 2'), findsNothing);
      await _count(tester, 3);
      await _waitForNext(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 of 2'), findsWidgets);
    });
  });

  group('a session', () {
    testWidgets('opens on the first dhikr with its count and note', (
      tester,
    ) async {
      await _open(tester, category: 'Before sleeping');
      expect(find.text(_first.text), findsOneWidget);
      expect(find.text('Dhikr 1 of 2'), findsOneWidget);
      expect(find.text('Repeat: 3'), findsOneWidget);
      expect(find.text('يقال قبل النوم'), findsOneWidget);
      expect(find.text('3'), findsOneWidget, reason: 'three left to say');
      expect(find.text('Reference: Muslim'), findsOneWidget);
    });

    testWidgets('each tap counts down; the last one moves on by itself', (
      tester,
    ) async {
      await _open(tester, category: 'Before sleeping');
      await _count(tester, 2);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await _count(tester);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_rounded), findsWidgets);
      expect(find.text('Dhikr 1 of 2'), findsOneWidget);
      await _waitForNext(tester);
      expect(find.text('Dhikr 2 of 2'), findsOneWidget);
    });

    testWidgets('a tap on the words counts too', (tester) async {
      await _open(tester, category: 'Before sleeping');
      await tester.tap(find.text(_first.text));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('next and previous move between the adhkar', (tester) async {
      await _open(tester, category: 'Before sleeping');
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_left_rounded),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Next dhikr'));
      await tester.pumpAndSettle();
      expect(find.text('Dhikr 2 of 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous dhikr'));
      await tester.pumpAndSettle();
      expect(find.text('Dhikr 1 of 2'), findsOneWidget);
    });

    testWidgets('the virtue opens on request', (tester) async {
      await _open(tester, category: 'Before sleeping');
      expect(find.text('Its virtue'), findsNothing);
      await tester.tap(find.text('Virtue'));
      await tester.pumpAndSettle();
      expect(find.text('Its virtue'), findsOneWidget);
    });

    testWidgets('finishing them all shows the closing card', (tester) async {
      await _open(tester, category: 'Before sleeping');
      await _count(tester, 3);
      await _waitForNext(tester);
      await _count(tester);
      await tester.pumpAndSettle();
      expect(find.text('You completed Before sleeping'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('All adhkar'), findsOneWidget);
      expect(find.text('2 of 2'), findsWidgets);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('starting again clears the category', (tester) async {
      await _open(tester, category: 'Before sleeping');
      await _count(tester, 3);
      await _waitForNext(tester);
      await _count(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Start again'));
      await tester.pumpAndSettle();
      expect(find.text('You completed Before sleeping'), findsNothing);
      expect(find.text('Dhikr 1 of 2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('it opens on the first dhikr not yet finished', (tester) async {
      await _open(tester, category: 'Before sleeping');
      await _count(tester, 3);
      await _waitForNext(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Before sleeping').last);
      await tester.pumpAndSettle();
      expect(find.text('Dhikr 2 of 2'), findsOneWidget);
    });

    testWidgets('in English the meaning is shown, in Arabic it is not', (
      tester,
    ) async {
      await _open(tester, category: 'Before sleeping');
      expect(find.text('How perfect Allah is'), findsOneWidget);
    });

    testWidgets('Arabic: Arabic-Indic digits, right to left', (tester) async {
      await _open(tester, locale: 'ar', category: 'أذكار النوم');
      expect(find.text('How perfect Allah is'), findsNothing);
      expect(find.text('الذكر ١ من ٢'), findsOneWidget);
      expect(find.text('٣'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('٣'))),
        TextDirection.rtl,
      );
    });
  });

  group('accessibility', () {
    testWidgets('a screen reader hears the count and can tap to count', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, category: 'Before sleeping');
      expect(tester.getSemantics(_counter).label, 'Said 0 of 3 times');
      tester.semantics.tap(find.semantics.byLabel('Said 0 of 3 times'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Said 1 of 3 times'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a category is one button for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      final node = tester.getSemantics(find.text('On waking'));
      expect(node.label, contains('0 of 1'));
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('fits at 200% text on a small phone', (tester) async {
      useSmallPhone(tester, textScale: 2);
      await _open(tester, tall: false);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Before sleeping').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _count(tester, 3);
      await _waitForNext(tester);
      await _count(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('You completed Before sleeping'), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets('tap targets, labels and contrast hold (dark: $dark)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        useSmallPhone(tester);
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _open(tester, tall: false);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tapVisible(tester, find.text('Before sleeping').last);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  group('privacy and content', () {
    final files = [
      for (final e in Directory(
        'lib/features/adhkar',
      ).listSync(recursive: true))
        if (e is File && e.path.endsWith('.dart')) e,
    ];

    test('the adhkar code has no network, location or sharing access', () {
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

    test('the words come only from the bundled data, never the code', () {
      for (final file in files) {
        expect(
          file.readAsStringSync(),
          isNot(matches(RegExp(r'[؀-ۿ]'))),
          reason: '${file.path} contains Arabic text',
        );
      }
    });
  });
}
