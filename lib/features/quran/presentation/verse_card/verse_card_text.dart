import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_flow.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// Verses laid out for one card or a few.
abstract interface class VerseCardBody {
  int get pageCount;

  /// The height card [page]'s verses take.
  double heightOf(int page);

  /// Draws card [page]'s verses in the middle of [room], their numbers in [number].
  void paint(Canvas canvas, int page, Rect room, Color ink, Color number);
}

/// The verses of one card, or of a few when they are long, for a build without the mushaf's lines
/// (see `MushafVerses`). The words are the source file's own,
/// set in the font the reader uses for them: nothing is cut, shortened or replaced. The number after
/// each verse is drawn beside its words, and long verses go on to another card between two words.
@immutable
class VerseCardText implements VerseCardBody {
  const VerseCardText._({
    required this.pages,
    required this.widths,
    required this.fontSize,
    required this.basmala,
    required this.riwaya,
  });

  /// Each card's words, in order. Joined by single spaces they are the verses with their numbers.
  final List<String> pages;
  final double fontSize;

  /// How wide each card's lines are: narrower than the room when that makes them more even.
  final List<double> widths;

  /// The sura's opening line, on a line of its own as in the reader; only over a first verse.
  final String? basmala;

  /// The reading the words are of, each in its own font.
  final QuranRiwaya riwaya;

  /// Larger than this and short verses look lost in their lines; smaller and the marks blur.
  static const largest = 34.0;
  static const smallest = 18.0;
  static const _step = 2.0;

  /// The most cards one share makes.
  static const mostPages = 6;

  /// Before a verse's number: a space no line breaks at.
  static const _tie = '\u00A0';

  /// The end-of-verse sign; the font draws the digits after it inside it.
  static const _end = '\u06DD';
  static final numbers = RegExp('$_tie$_end[٠-٩]+');

  static TextStyle style(double size, Color color) => TextStyle(
    fontFamily: AppFonts.quran,
    fontSize: size,
    height: AppLineHeight.readingArabic + 0.1,
    color: color,
  );

  /// Lays out verses [from] to [to] of [sura] in a space of [room], as large as fits one card.
  /// [opening] is the line over the sura in a reading other than Hafs, whose first verses do not have
  /// it in them.
  factory VerseCardText.of(
    QuranText text, {
    required int sura,
    required int from,
    required int to,
    required Size room,
    QuranRiwaya riwaya = QuranRiwaya.hafs,
    String? opening,
  }) {
    final inVerse = from == 1 && riwaya == QuranRiwaya.hafs
        ? leadingBasmala(text, sura)
        : null;
    final basmala = inVerse ?? (from == 1 ? opening : null);
    final words = [
      for (var n = from; n <= to; n++)
        '${_own(text.verse(sura, n).text, n == 1 ? inVerse : null)}'
            '$_tie$_end${Digits.arabicIndicDigits.format(n)}',
    ].join(' ').split(' ');
    for (var size = largest; size >= smallest; size -= _step) {
      if (_fits(words, 0, words.length, basmala, riwaya, size, room) &&
          _evenWidth(words.join(' '), basmala, riwaya, size, room) != null) {
        return VerseCardText._set(
          [words.join(' ')],
          size,
          basmala,
          riwaya,
          room,
        );
      }
    }
    // The fewest cards, then as even as they can be, so the last is not left with a word or two.
    var pages = _split(words, basmala, riwaya, room);
    for (var share = 0.95; share > 0.4; share -= 0.05) {
      final tighter = _split(
        words,
        basmala,
        riwaya,
        Size(room.width, room.height * share),
      );
      if (tighter.length > pages.length) break;
      pages = tighter;
    }
    return VerseCardText._set(pages, smallest, basmala, riwaya, room);
  }

  factory VerseCardText._set(
    List<String> pages,
    double size,
    String? basmala,
    QuranRiwaya riwaya,
    Size room,
  ) => VerseCardText._(
    pages: pages,
    fontSize: size,
    basmala: basmala,
    riwaya: riwaya,
    widths: [
      for (final (i, words) in pages.indexed)
        _evenWidth(words, i == 0 ? basmala : null, riwaya, size, room) ??
            room.width,
    ],
  );

  /// The narrowest lines that take no more height than the room has and no more lines than its
  /// full width does, so the last line is not one word; and none that starts with a pause mark,
  /// which belongs to the word before it. Null when there is no such width.
  static double? _evenWidth(
    String words,
    String? basmala,
    QuranRiwaya riwaya,
    double size,
    Size room,
  ) {
    double? best;
    int? lines;
    for (var width = room.width; width > room.width * 0.5; width -= 6) {
      final painter = _layout(
        words,
        basmala,
        riwaya,
        size,
        width,
        _plain,
        _plain,
      );
      final count = painter.computeLineMetrics().length;
      final clean = !_startsWithMark(painter);
      final tall = painter.height > room.height;
      painter.dispose();
      if (tall || (lines != null && count > lines)) break;
      if (clean) {
        best = width;
        lines = count;
      }
    }
    return best;
  }

  static const _plain = Color(0xFF000000);
  static final _mark = RegExp('^[\u06D6-\u06DC]');

  static bool _startsWithMark(TextPainter painter) {
    final text = painter.text!.toPlainText();
    var at = 0;
    while (at < text.length) {
      final end = painter.getLineBoundary(TextPosition(offset: at)).end;
      if (end <= at) return false;
      if (at > 0 && _mark.hasMatch(text.substring(at))) return true;
      at = end;
    }
    return false;
  }

  /// A first verse without the opening line, which has a line of its own.
  static String _own(String verse, String? basmala) =>
      basmala == null ? verse : verse.substring(basmala.length + 1);

  static List<String> _split(
    List<String> words,
    String? basmala,
    QuranRiwaya riwaya,
    Size room,
  ) {
    final pages = <String>[];
    var start = 0;
    while (start < words.length) {
      final opening = start == 0 ? basmala : null;
      // The longest run of words that fits, found by halving; always at least one.
      var low = start + 1, high = words.length;
      while (low < high) {
        final mid = (low + high + 1) ~/ 2;
        _fits(words, start, mid, opening, riwaya, smallest, room)
            ? low = mid
            : high = mid - 1;
      }
      // A pause mark stays on the card of its word.
      while (low < words.length &&
          low - start > 2 &&
          _mark.hasMatch(words[low])) {
        low--;
      }
      pages.add(words.sublist(start, low).join(' '));
      start = low;
    }
    return pages;
  }

  static bool _fits(
    List<String> words,
    int start,
    int end,
    String? basmala,
    QuranRiwaya riwaya,
    double size,
    Size room,
  ) {
    final painter = _layout(
      words.sublist(start, end).join(' '),
      basmala,
      riwaya,
      size,
      room.width,
      _plain,
      _plain,
    );
    final fits = painter.height <= room.height;
    painter.dispose();
    return fits;
  }

  @override
  int get pageCount => pages.length;

  @override
  double heightOf(int page) {
    final verses = painter(page, ink: _plain, number: _plain);
    final height = verses.height;
    verses.dispose();
    return height;
  }

  @override
  void paint(Canvas canvas, int page, Rect room, Color ink, Color number) {
    final verses = painter(page, ink: ink, number: number);
    verses
      ..paint(canvas, room.center - Offset(verses.width / 2, verses.height / 2))
      ..dispose();
  }

  /// The words of card [page], centred. The caller disposes of it.
  TextPainter painter(int page, {required Color ink, required Color number}) =>
      _layout(
        pages[page],
        page == 0 ? basmala : null,
        riwaya,
        fontSize,
        widths[page],
        ink,
        number,
      );

  static TextPainter _layout(
    String words,
    String? basmala,
    QuranRiwaya riwaya,
    double size,
    double width,
    Color ink,
    Color number,
  ) {
    final spans = <TextSpan>[
      if (basmala != null)
        TextSpan(
          text: '$basmala\n',
          // It is from the text of Hafs, and the other fonts do not have all its letters.
          style: const TextStyle(fontFamily: AppFonts.quran),
        ),
    ];
    words.splitMapJoin(
      numbers,
      onMatch: (m) {
        spans.add(
          TextSpan(
            text: m[0],
            // The other readings' fonts have no such sign.
            style: TextStyle(color: number, fontFamily: AppFonts.quran),
          ),
        );
        return '';
      },
      onNonMatch: (s) {
        if (s.isNotEmpty) spans.add(TextSpan(text: s));
        return '';
      },
    );
    return TextPainter(
      text: TextSpan(
        style: style(size, ink).forRiwaya(riwaya),
        children: spans,
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: width);
  }

  @override
  bool operator ==(Object other) =>
      other is VerseCardText &&
      other.fontSize == fontSize &&
      other.basmala == basmala &&
      other.riwaya == riwaya &&
      listEquals(other.widths, widths) &&
      other.pages.join('\n') == pages.join('\n');

  @override
  int get hashCode =>
      Object.hash(fontSize, basmala, riwaya, Object.hashAll(pages));
}
