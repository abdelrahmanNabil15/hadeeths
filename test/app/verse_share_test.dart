import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_painter.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../support/fake_backend.dart';
import '../support/greeting_fakes.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';

Future<FakeImageSharer> _open(
  WidgetTester tester, {
  String locale = 'en',
  bool cards = true,
  double textScale = 1,
  int verse = 3,
}) async {
  tester.view.physicalSize = const Size(700, 2600);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final sharer = FakeImageSharer();
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: FeatureFlags(quran: true, shareCards: cards),
    quran: FakeQuranSource(),
    quranUserData: InMemoryQuranUserData(),
    imageSharer: sharer,
  );
  final arabic = locale == 'ar';
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(arabic ? 'المصحف' : 'Quran'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(arabic ? '٢. البقرة' : '2. Al-Baqarah'));
  await tester.pumpAndSettle();
  await longPressVerse(tester, placeholderVerse(2, verse));
  return sharer;
}

Future<void> _openCards(WidgetTester tester, {bool arabic = false}) async {
  await tester.tap(find.text(arabic ? 'مشاركة الآيات' : 'Share verses'));
  await tester.pumpAndSettle();
}

VerseCardPainter _card(WidgetTester tester, VerseCardDesign design) => tester
    .widgetList<CardFrame>(find.byType(CardFrame, skipOffstage: false))
    .map((frame) => frame.painter)
    .whereType<VerseCardPainter>()
    .firstWhere((painter) => painter.design == design);

/// The test's text has no mushaf lines, so its verses are a paragraph.
List<String> _verses(VerseCardPainter card) =>
    (card.text as VerseCardText).pages;

/// Opens the list for one end ('From' or 'To') and picks [verse].
Future<void> _pick(WidgetTester tester, String end, int verse) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^$end: ')));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, '$verse'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a long press offers it only when cards can be shared', (
    tester,
  ) async {
    await _open(tester, cards: false);
    expect(find.text('Share verses'), findsNothing);
    expect(find.text('Bookmark this verse'), findsOneWidget);
  });

  testWidgets('verses are added and removed, and the card is shared', (
    tester,
  ) async {
    final sharer = await _open(tester);
    await _openCards(tester);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    var card = _card(tester, VerseCardDesign.mushaf);
    expect(_verses(card).join(' '), startsWith(placeholderVerse(2, 3)));
    expect(card.labels.reference, 'Surah Al-Baqarah, verse 3');

    await _pick(tester, 'To', 4);
    card = _card(tester, VerseCardDesign.mushaf);
    expect(_verses(card).join(' '), contains(placeholderVerse(2, 4)));
    expect(card.labels.reference, 'Surah Al-Baqarah, verses 3–4');

    await _pick(tester, 'From', 2);
    card = _card(tester, VerseCardDesign.mushaf);
    expect(card.labels.reference, 'Surah Al-Baqarah, verses 2–4');
    expect(_verses(card).join(' '), startsWith(placeholderVerse(2, 2)));

    await _pick(tester, 'From', 3);
    // It never ends before it begins.
    await tester.tap(find.bySemanticsLabel(RegExp('^To: ')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, '2'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, '3'));
    await tester.pumpAndSettle();
    card = _card(tester, VerseCardDesign.mushaf);
    expect(card.labels.reference, 'Surah Al-Baqarah, verse 3');
    // The mushaf card has one shape; the others are a story or a post.
    expect(find.text('Post'), findsNothing);
    await tester.drag(find.byType(PageView).last, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 100 && sharer.shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    expect(sharer.text, 'Surah Al-Baqarah, verse 3');
    final size = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(sharer.shared.single);
      final image = (await codec.getNextFrame()).image;
      return (image.width, image.height);
    });
    expect(size, (1080, 1350));
  });

  testWidgets('the design and the shape are kept for the next verse', (
    tester,
  ) async {
    await _open(tester);
    await _openCards(tester);
    await tester.drag(find.byType(PageView).last, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await longPressVerse(tester, placeholderVerse(2, 3));
    await _openCards(tester);
    expect(_card(tester, VerseCardDesign.night).format.name, 'post');
    expect(
      find.bySemanticsLabel('Card design: Night, Surah Al-Baqarah, verse 3'),
      findsOneWidget,
    );
  });

  testWidgets('the words alone can be shared', (tester) async {
    final sharer = await _open(tester);
    await _openCards(tester);
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(sharer.shared, isEmpty);
    expect(
      sharer.text,
      '${placeholderVerse(2, 3)} ﴿٣﴾\n\nSurah Al-Baqarah, verse 3\ntanzil.net',
    );
  });

  testWidgets('a failed share says so, and can be tried again', (tester) async {
    final sharer = await _open(tester);
    sharer.fail = true;
    await _openCards(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
        if (find.byType(SnackBar).evaluate().isNotEmpty) break;
      }
    });
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      isTrue,
    );
  });

  testWidgets('fits a small phone and 200% text, in both languages', (
    tester,
  ) async {
    for (final locale in ['ar', 'en']) {
      await _open(tester, locale: locale, textScale: 2);
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      tester.takeException(); // The reader behind it is not what is tested.
      final option = find.text(
        locale == 'ar' ? 'مشاركة الآيات' : 'Share verses',
      );
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(find.byType(CardStudio), findsOneWidget);
      expect(tester.takeException(), isNull, reason: locale);
    }
  });
}
