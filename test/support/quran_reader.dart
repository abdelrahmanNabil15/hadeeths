import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_paragraph.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

/// The reader sets the verses of each mushaf page of a sura as one paragraph. This is the text of each
/// verse in them, in order, taken from the spans that react to a long press (the numbers and spaces are not verses).
List<String> verseTexts(WidgetTester tester) {
  bool isPage(Widget w) =>
      w is VerseParagraph &&
      ((w.text as TextSpan).children ?? const []).any(
        (s) => s is TextSpan && s.recognizer is LongPressGestureRecognizer,
      );
  return [
    for (final paragraph in tester.widgetList<VerseParagraph>(
      find.byWidgetPredicate(isPage),
    ))
      for (final span in (paragraph.text as TextSpan).children!)
        if (span is TextSpan && span.recognizer is LongPressGestureRecognizer)
          span.text!,
  ];
}

/// Long-presses the verse whose text is [verse], on the words themselves.
Future<void> longPressVerse(WidgetTester tester, String verse) async {
  final render = tester.renderObject<RenderParagraph>(
    find
        .byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('$verse '),
        )
        .first,
  );
  final start = render.text.toPlainText().indexOf('$verse ');
  final boxes = render.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + verse.length),
  );
  await tester.longPressAt(render.localToGlobal(boxes.first.toRect().center));
  await tester.pumpAndSettle();
}

/// Turns to the next page of the mushaf: pages are right to left, so the next one is dragged in from
/// the left.
Future<void> turnPage(WidgetTester tester) async {
  await tester.fling(find.byType(PageView), const Offset(500, 0), 2000);
  await tester.pumpAndSettle();
}

Finder _readingOption(String label) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(label));

/// Whether the reader offers [label] among its reading options.
Future<bool> offersReadingOption(
  WidgetTester tester,
  AppLocalizations l10n,
  String label,
) async {
  await tester.tap(find.byTooltip(l10n.quranReadingOptions));
  await tester.pumpAndSettle();
  final offered = _readingOption(label).evaluate().isNotEmpty;
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
  return offered;
}

/// Taps [label] among the reading options.
Future<void> chooseReadingOption(
  WidgetTester tester,
  AppLocalizations l10n,
  String label,
) async {
  await tester.tap(find.byTooltip(l10n.quranReadingOptions));
  await tester.pumpAndSettle();
  await tester.tap(_readingOption(label));
}

/// Checks which layout the reading options mark as the one in use.
Future<void> expectReadingMode(
  WidgetTester tester,
  AppLocalizations l10n,
  QuranReadingMode mode,
) async {
  await tester.tap(find.byTooltip(l10n.quranReadingOptions));
  await tester.pumpAndSettle();
  final check = find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byIcon(Icons.check),
  );
  expect(
    find.descendant(
      of: find.ancestor(of: check, matching: find.byType(ListTile)),
      matching: find.text(
        mode == QuranReadingMode.mushaf
            ? l10n.quranReadingModeMushaf
            : l10n.quranReadingModeVerseByVerse,
      ),
    ),
    findsOneWidget,
  );
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
}
