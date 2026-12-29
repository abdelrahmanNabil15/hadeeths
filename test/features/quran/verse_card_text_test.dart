import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_painter.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

const _black = Color(0xFF000000);

/// Where the app has the font of [family].
String pubspecFont(String family) => RegExp(
  'family: $family\\s+fonts:\\s+- asset: (\\S+)',
).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;

/// The source's own words on the cards: everything but the drawn numbers.
String _words(VerseCardText card) => [
  ?card.basmala,
  ...card.pages,
].join(' ').replaceAll(VerseCardText.numbers, '');

void main() {
  late QuranText text;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('AmiriQuran')
      ..addFont(rootBundle.load('assets/fonts/AmiriQuran.ttf'));
    await font.load();
    text = QuranText.parseTanzil(
      File('assets/quran/quran-uthmani.txt').readAsStringSync(),
    );
  });

  VerseCardText lay(
    int sura,
    int from,
    int to, {
    VerseCardDesign design = VerseCardDesign.mushaf,
    CardFormat format = CardFormat.story,
  }) => VerseCardText.of(
    text,
    sura: sura,
    from: from,
    to: to,
    room: VerseCardLayout.of(design, format).room,
  );

  void check(VerseCardText card, Size room, String source, String where) {
    expect(_words(card), source, reason: where);
    for (var page = 0; page < card.pages.length; page++) {
      final painter = card.painter(page, ink: _black, number: _black);
      expect(painter.height, lessThanOrEqualTo(room.height), reason: where);
      expect(painter.didExceedMaxLines, isFalse, reason: where);
      for (final line in painter.computeLineMetrics()) {
        expect(line.width, lessThan(room.width + 0.1), reason: where);
      }
      painter.dispose();
    }
  }

  // In parts, so a failure says where.
  for (final (from, to) in [(1, 4), (5, 9), (10, 20), (21, 36), (37, 114)]) {
    test('suras $from to $to: every verse is whole and inside its card', () {
      // The smallest field of all: whatever fits here fits every card.
      final room = VerseCardLayout.of(
        VerseCardDesign.mihrab,
        CardFormat.post,
      ).room;
      for (var sura = from; sura <= to; sura++) {
        for (final verse in text.sura(sura)) {
          final card = lay(
            sura,
            verse.number,
            verse.number,
            design: VerseCardDesign.mihrab,
            format: CardFormat.post,
          );
          check(card, room, verse.text, '$sura:${verse.number}');
        }
      }
    });
  }

  test('the longest verse is whole on every design, in both shapes', () {
    for (final design in VerseCardDesign.values) {
      for (final format in CardFormat.values) {
        final card = lay(2, 282, 282, design: design, format: format);
        check(
          card,
          VerseCardLayout.of(design, format).room,
          text.verse(2, 282).text,
          '$design $format',
        );
        expect(card.fontSize, VerseCardText.smallest);
        expect(card.pages.length, inInclusiveRange(1, 6));
      }
    }
  });

  for (final (riwaya, family) in [
    (QuranRiwaya.warsh, 'KFGQPCWarsh'),
    (QuranRiwaya.qalun, 'KFGQPCQalun'),
  ]) {
    test('a verse of ${riwaya.name} is whole, in its font and count', () async {
      final own = RiwayaText.parse(
        riwaya,
        File('assets/quran/quran-${riwaya.name}.txt').readAsStringSync(),
      ).ownVerses;
      final font = pubspecFont(family);
      await (FontLoader(family)..addFont(rootBundle.load(font))).load();
      final room = VerseCardLayout.of(
        VerseCardDesign.mihrab,
        CardFormat.post,
      ).room;
      final opening = text.verse(1, 1).text;
      for (final (sura, verse) in [(1, 1), (1, 7), (2, 1), (2, 281), (9, 1)]) {
        final card = VerseCardText.of(
          own,
          sura: sura,
          from: verse,
          to: verse,
          room: room,
          riwaya: riwaya,
          opening: sura == 9 ? null : opening,
        );
        final over = verse == 1 && sura != 9;
        expect(card.basmala, over ? opening : null);
        check(
          card,
          room,
          [if (over) opening, own.verse(sura, verse).text].join(' '),
          '$sura:$verse',
        );
        final painter = card.painter(0, ink: _black, number: _black);
        final TextSpan(:style, :children) = painter.text! as TextSpan;
        expect(style!.fontFamily, family);
        // The font of the reading does not have every letter of the opening line.
        for (final span in children!.cast<TextSpan>()) {
          expect(
            span.style?.fontFamily,
            span.text!.contains(opening) ||
                    VerseCardText.numbers.hasMatch(span.text!)
                ? 'AmiriQuran'
                : null,
          );
        }
        painter.dispose();
      }
    });
  }

  test('the opening line stands alone, as the reader shows it', () {
    final basmala = text.verse(1, 1).text;
    expect(lay(1, 1, 1).basmala, isNull);
    expect(lay(1, 1, 1).pages.single, startsWith(basmala));
    expect(lay(2, 1, 1).basmala, basmala);
    expect(lay(2, 1, 1).pages.single, isNot(contains(basmala)));
    expect(lay(9, 1, 1).basmala, isNull);
    expect(lay(2, 2, 2).basmala, isNull);
    // Within its verse it is the verse's own.
    expect(lay(27, 30, 30).pages.single, contains(basmala));
  });

  test('each verse ends with its number, never parted from its last word', () {
    final card = lay(112, 1, 4);
    expect(
      VerseCardText.numbers.allMatches(card.pages.single).map((m) => m[0]),
      [
        for (final n in ['١', '٢', '٣', '٤']) '\u00A0\u06DD$n',
      ],
    );
  });

  test('a pause mark never opens a line or a card', () {
    final mark = RegExp('^[\u06D6-\u06DC]');
    final broken = <String>[];
    for (final verse in text.sura(2)) {
      final card = lay(2, verse.number, verse.number);
      for (var page = 0; page < card.pages.length; page++) {
        expect(card.pages[page], isNot(matches(mark)));
        final painter = card.painter(page, ink: _black, number: _black);
        final words = painter.text!.toPlainText();
        for (var at = 0; at < words.length;) {
          final end = painter.getLineBoundary(TextPosition(offset: at)).end;
          if (end <= at) break;
          if (mark.hasMatch(words.substring(at))) {
            broken.add('${verse.number}/$page');
          }
          at = end;
        }
        painter.dispose();
      }
    }
    expect(broken, isEmpty);
  });
}
