import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/mushaf_verses.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_painter.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

void main() {
  late MushafLines lines;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('KFGQPCHafs')
      ..addFont(rootBundle.load('assets/fonts/UthmanicHafs1Ver18.ttf'));
    await font.load();
    final plain = MushafLines.parse(
      File('assets/quran/mushaf-madinah-lines.txt').readAsStringSync(),
    );
    lines = plain.withGlyphs(
      MushafGlyphs.parse(
        File('assets/quran/mushaf-qcf-v2-glyphs.txt').readAsStringSync(),
        plain,
      ),
    );
  });

  final room = VerseCardLayout.of(VerseCardDesign.mihrab, CardFormat.post).room;

  MushafVerses lay(int sura, int from, int to, {bool qcf = false}) =>
      MushafVerses.of(
        lines,
        sura: sura,
        from: from,
        to: to,
        room: room,
        family: (page) => qcf ? 'QCF2_P$page' : null,
      )!;

  /// Every verse's words and glyphs in order, its number last, from the files themselves.
  final all = <VerseRef, ({List<String> words, List<String> glyphs})>{};
  setUpAll(() {
    for (var page = 1; page <= lines.pages; page++) {
      for (final (i, line) in lines.page(page).indexed) {
        if (line is! VerseLine) continue;
        final glyphs = lines.glyphs!.page(page)[i]!;
        for (final (p, piece) in line.pieces.indexed) {
          final verse = all[piece.ref] ??= (words: [], glyphs: []);
          verse.words.addAll([
            ...piece.words,
            if (piece.endsHere) arabicIndicDigits(piece.verse),
          ]);
          verse.glyphs.addAll([...glyphs[p].words, ?glyphs[p].end]);
        }
      }
    }
  });

  /// The lines of [card] without the opening line above a first verse.
  List<List<({String text, double left, double right, bool number})>> rowsOf(
    MushafVerses card, {
    required bool opening,
  }) {
    final rows = card.drawn.expand((c) => c).toList();
    if (!opening) return rows;
    expect(rows.first, hasLength(1));
    return rows.sublist(1);
  }

  for (final qcf in [false, true]) {
    test('every verse is whole, in order and inside the card '
        '(${qcf ? 'page fonts' : 'bundled font'})', () {
      expect(all, hasLength(6236));
      all.forEach((ref, expected) {
        final card = lay(ref.sura, ref.verse, ref.verse, qcf: qcf);
        final rows = rowsOf(
          card,
          opening: ref.verse == 1 && ref.sura != 1 && ref.sura != 9,
        );
        expect(
          [for (final row in rows) ...row.map((t) => t.text)],
          qcf ? expected.glyphs : expected.words,
          reason: '$ref',
        );
        for (final (i, row) in rows.indexed) {
          expect(row.first.number, isFalse, reason: '$ref opens on a number');
          expect(row.last.left, greaterThan(-0.1), reason: '$ref');
          expect(row.first.right, lessThan(room.width + 0.1), reason: '$ref');
          if (rows.length == 1) continue;
          // Every line begins at the start of the line, and all but the last fill it.
          expect(row.first.right, closeTo(room.width, 0.1), reason: '$ref');
          if (i < rows.length - 1 && row.length > 1) {
            expect(row.last.left, closeTo(0, 0.1), reason: '$ref');
          }
        }
        for (var c = 0; c < card.pageCount; c++) {
          expect(card.heightOf(c), lessThan(room.height + 0.1), reason: '$ref');
        }
      });
    });
  }

  test('several verses run on, one after the other', () {
    for (final (sura, from, to) in [(94, 1, 8), (2, 1, 5), (2, 284, 286)]) {
      final rows = rowsOf(lay(sura, from, to), opening: from == 1);
      expect(
        [for (final row in rows) ...row.map((t) => t.text)],
        [for (var v = from; v <= to; v++) ...all[VerseRef(sura, v)]!.words],
      );
    }
  });

  test('a piece of one line goes to the middle', () {
    final row = lay(94, 5, 5).drawn.single.single;
    expect(row.last.left, closeTo(room.width - row.first.right, 0.1));
  });

  test('the shorter the verses, the larger the writing', () {
    expect(
      lay(112, 1, 4).heightOf(0) / lay(112, 1, 4).drawn.single.length,
      greaterThan(
        lay(2, 255, 255).heightOf(0) / lay(2, 255, 255).drawn.first.length,
      ),
    );
  });

  test('verses on two cards are written large enough to fill them', () {
    final card = lay(2, 1, 10);
    expect(card.pageCount, greaterThan(1));
    for (var c = 0; c < card.pageCount; c++) {
      expect(card.heightOf(c), greaterThan(room.height * 0.7));
    }
  });

  test('a whole page is line for line as printed', () {
    for (final qcf in [false, true]) {
      for (var page = 1; page <= lines.pages; page++) {
        final sheet = MushafSheet.of(
          lines,
          page,
          width: 312,
          family: (page) => qcf ? 'QCF2_P$page' : null,
        );
        final glyphs = lines.glyphs!.page(page);
        expect(sheet.drawn, [
          for (final (i, line) in lines.page(page).indexed)
            if (line is BasmalaLine)
              [qcf ? lines.glyphs!.basmala.join(' ') : line.text]
            else if (line is VerseLine)
              [
                for (final (p, piece) in line.pieces.indexed)
                  if (qcf) ...[
                    ...glyphs[i]![p].words,
                    ?glyphs[i]![p].end,
                  ] else ...[
                    ...piece.words,
                    if (piece.endsHere) arabicIndicDigits(piece.verse),
                  ],
              ],
        ], reason: 'page $page');
      }
    }
  });

  test('the mushaf card is only as tall as its verses', () {
    final room = VerseCardLayout.of(
      VerseCardDesign.mushaf,
      CardFormat.story,
    ).room;
    MushafVerses card(int sura, int from, int to) => MushafVerses.of(
      lines,
      sura: sura,
      from: from,
      to: to,
      room: room,
      family: (_) => null,
      largest: 22,
    )!;
    // Nuh 24 fits one line, and stays on it.
    expect(card(71, 24, 24).drawn.single, hasLength(1));
    expect(
      card(71, 24, 24).heightOf(0),
      lessThan(card(2, 255, 255).heightOf(0) / 3),
    );
  });
}
