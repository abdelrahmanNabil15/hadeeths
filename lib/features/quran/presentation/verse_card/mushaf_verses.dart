import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_text.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_line_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_surah_header.dart';

typedef _Spaces = ({double least, double usual, double widest});

/// Verses set as a mushaf sets them, in the page's own font with its own verse ornaments: they
/// begin at the start of a line, every line runs edge to edge, and the last one ends where its
/// words do. The writing is as large as the card has room for; long verses go on to more cards.
///
/// Until a page's font is there its words are set in the bundled mushaf font, as the reader does.
class MushafVerses implements VerseCardBody {
  const MushafVerses._(this._cards, this._size);

  final List<List<List<_Token>>> _cards;

  /// The writing's size; a line's height follows from it as on the page.
  final double _size;

  static const _largest = 40.0;
  static const _smallest = 19.0;

  /// A line's height for writing of size 1, the page's own proportion.
  static const _pitch =
      MushafLinePage.lineHeightFactor / MushafLinePage.qcfFontSizeFactor;

  /// The space between two words, as shares of the size: the least, the usual, and the widest a
  /// line is pulled to before other breaks or sizes are tried. The page fonts' words carry their
  /// own space, and stand as close as the calligrapher set them.
  static const _own = (least: 0.0, usual: 0.05, widest: 0.32);
  static const _loose = (least: 0.14, usual: 0.26, widest: 0.62);

  static _Spaces _spacesOf(Iterable<_Word> words) =>
      words.every((w) => w.family != null) ? _own : _loose;

  /// The bundled font's letters are larger for their size than the page fonts'.
  static const _bundled =
      MushafLinePage.lineHeightFactor *
      MushafLinePage.fontSizeFactor /
      MushafLinePage.qcfFontSizeFactor;

  /// Lays out verses [from] to [to] of [sura]; null when these lines do not hold them all. Only a
  /// single line is written larger than [largest].
  static MushafVerses? of(
    MushafLines lines, {
    required int sura,
    required int from,
    required int to,
    required Size room,
    required String? Function(int page) family,
    double largest = _largest,
  }) {
    final start = lines.pageOf(VerseRef(sura, from));
    if (start == null || lines.pageOf(VerseRef(sura, to)) == null) return null;
    final words = <_Word>[];
    _Word? basmala;
    pages:
    for (var page = start; page <= lines.pages; page++) {
      final onPage = lines.page(page);
      for (final (i, line) in onPage.indexed) {
        if (line is! VerseLine) continue;
        for (final (p, piece) in line.pieces.indexed) {
          if (piece.sura != sura || piece.verse < from) continue;
          if (piece.verse > to) break pages;
          final before = i == 0 ? null : onPage[i - 1];
          if (words.isEmpty && from == 1 && before is BasmalaLine) {
            basmala = _basmala(lines, before, family(1));
          }
          final glyphs = lines.glyphs?.page(page)[i]?[p];
          final font = glyphs == null ? null : family(page);
          final own = font == null ? piece.words : glyphs!.words;
          final end = !piece.endsHere
              ? null
              : font == null
              ? arabicIndicDigits(piece.verse)
              : glyphs!.end;
          words.addAll([for (final word in own) _Word(word, font)]);
          if (end == null) continue;
          // The number never begins a line: it belongs to the word before it.
          words.add(
            _Word(end, font, before: words.isEmpty ? null : words.removeLast()),
          );
        }
      }
    }
    if (words.isEmpty) return null;

    int most(double size) => math.max(1, room.height ~/ (size * _pitch));
    final opening = basmala == null ? 0 : 1;
    // As few cards as the smallest writing needs, then the largest writing that fits them.
    var size = _smallest;
    var rows = _break(words, room.width / size, anyhow: true)!;
    final n = ((rows.length + opening) / most(size)).ceil();
    // What fits one line stays on one line where the writing is not to grow anyway.
    final spaces = _spacesOf(words);
    final natural = words.fold(0.0, (sum, w) => sum + w.width);
    final one = largest < _largest && rows.length == 1
        ? room.width / (natural + spaces.least * (words.length - 1))
        : 0.0;
    if (one >= _smallest) size = one.clamp(_smallest, _largest);
    for (var larger = _largest; larger > size; larger--) {
      final broken = _break(words, room.width / larger);
      if (broken == null || (larger > largest && broken.length > 1)) continue;
      if (one > 0 && broken.length > 1) break;
      if (broken.length + opening <= n * most(larger)) {
        size = larger;
        rows = broken;
        break;
      }
    }
    final set = [
      if (basmala != null) _set([basmala], size, room.width, centred: true),
      for (final (i, row) in rows.indexed)
        _set(
          row,
          size,
          room.width,
          last: i == rows.length - 1,
          centred: rows.length == 1,
        ),
    ];
    // The lines are shared out as evenly as they come.
    return MushafVerses._([
      for (var c = 0; c < n; c++)
        set.sublist(set.length * c ~/ n, set.length * (c + 1) ~/ n),
    ], size);
  }

  static _Word _basmala(MushafLines lines, BasmalaLine line, String? family) {
    final glyphs = family == null ? null : lines.glyphs?.basmala;
    return glyphs == null
        ? _Word(line.text, null)
        : _Word(glyphs.join(' '), family);
  }

  /// Breaks [words] into lines [width] wide (in sizes) with their spaces as even as can be. Null
  /// when some line would have to be pulled too far apart, unless [anyhow].
  static List<List<_Word>>? _break(
    List<_Word> words,
    double width, {
    bool anyhow = false,
  }) {
    final n = words.length;
    final spaces = _spacesOf(words);
    // The best way to set the words from each one on: its cost, and where its first line ends.
    final cost = List<double>.filled(n + 1, double.infinity)..[n] = 0;
    final next = List<int>.filled(n + 1, n);
    for (var i = n - 1; i >= 0; i--) {
      var natural = 0.0;
      for (var j = i + 1; j <= n; j++) {
        natural += words[j - 1].width;
        final gaps = j - i - 1;
        if (natural + gaps * spaces.least > width && gaps > 0) break;
        final double line;
        if (j == n) {
          // The last line is not pulled; one short word alone there is a poor end.
          line = natural < width * 0.2 && i > 0 ? 0.3 : 0;
        } else {
          final gap = gaps == 0 ? 9.0 : (width - natural) / gaps;
          if (gap > spaces.widest && !anyhow) continue;
          line = (gap - spaces.usual) * (gap - spaces.usual);
        }
        if (line + cost[j] < cost[i]) {
          cost[i] = line + cost[j];
          next[i] = j;
        }
      }
    }
    if (cost[0].isInfinite) return null;
    // Even a word alone must fit its line.
    if (!anyhow && words.any((w) => w.width > width)) return null;
    return [for (var i = 0; i < n; i = next[i]) words.sublist(i, next[i])];
  }

  static List<_Token> _set(
    List<_Word> row,
    double size,
    double room, {
    bool last = false,
    bool centred = false,
  }) {
    final natural = row.fold(0.0, (sum, w) => sum + w.width) * size;
    final gaps = row.length - 1;
    var gap = _spacesOf(row).usual * size;
    if (gaps > 0) {
      final full = (room - natural) / gaps;
      gap = last || centred ? math.min(gap, full) : full;
    }
    final fit = math.min(1.0, room / (natural + gap * gaps));
    var right = centred ? (room + (natural + gap * gaps) * fit) / 2 : room;
    final tokens = <_Token>[];
    for (final word in row) {
      for (final part in [?word.before, word]) {
        final w = part.own * size * fit;
        right -= w + part.lead * size * fit;
        tokens.add(
          _Token(
            text: part.text,
            family: part.family,
            size: part.scale * size * fit,
            left: right,
            width: w,
            number: part.isNumber,
          ),
        );
      }
      right -= gap;
    }
    return tokens;
  }

  @override
  int get pageCount => _cards.length;

  static TextPainter _painter(
    String text,
    String? family,
    double size,
    Color color, {
    double edge = 0,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: family ?? mushafFontFamily,
        fontSize: size,
        height: 1,
        color: edge > 0 ? null : color,
        foreground: edge > 0
            ? (Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = edge)
            : null,
        // The calligraphy's outlines overlap: a synthesised bold would hollow them.
        fontWeight: FontWeight.normal,
      ),
    ),
    textDirection: TextDirection.rtl,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, int page, Rect room, Color ink, Color number) {
    final rows = _cards[page];
    // A few lines stand a little further apart than on the page.
    final own = _size * _pitch;
    final pitch = own * (room.height / (rows.length * own)).clamp(1, 1.15);
    var y = room.center.dy - pitch * rows.length / 2;
    for (final row in rows) {
      for (final token in row) {
        token.paint(canvas, room.left, y + pitch / 2, ink, number);
      }
      y += pitch;
    }
  }

  @override
  double heightOf(int page) => _cards[page].length * _size * _pitch;

  /// Every word and number drawn, in order, one list per line (for tests).
  @visibleForTesting
  List<List<List<({String text, double left, double right, bool number})>>>
  get drawn => [
    for (final card in _cards)
      [
        for (final row in card)
          [
            for (final t in row)
              (
                text: t.text,
                left: t.left,
                right: t.left + t.width,
                number: t.number,
              ),
          ],
      ],
  ];
}

/// A whole page of the mushaf, line for line as printed.
class MushafSheet implements VerseCardBody {
  const MushafSheet._(this._rows, this._suraNames, this.width);

  /// A line's words, or the sura whose band stands there.
  final List<(List<_Token>, int?)> _rows;
  final String? _suraNames;
  final double width;

  static const _pitch = MushafLinePage.lineHeightFactor * 1.2;

  static MushafSheet of(
    MushafLines lines,
    int page, {
    required double width,
    required String? Function(int page) family,
    String? suraNames,
  }) {
    final glyphs = lines.glyphs?.page(page);
    final font = glyphs == null ? null : family(page);
    // The two opening pages are a few centred lines of larger writing.
    final opening = page <= 2;
    // As large as the page's widest line allows, so its lines run edge to edge as printed.
    var size = width * MushafLinePage.qcfFontSizeFactor * (opening ? 1.25 : 1);
    if (font != null && !opening) {
      final widest = glyphs!.nonNulls
          .map(
            (line) => line
                .expand((g) => [...g.words, ?g.end])
                .fold(0.0, (sum, word) => sum + _Word(word, font).own),
          )
          .reduce(math.max);
      size = math.min(size * 1.3, width / widest);
    }
    return MushafSheet._(
      [
        for (final (i, line) in lines.page(page).indexed)
          switch (line) {
            SuraNameLine(:final sura) => (const [], sura),
            BasmalaLine() => (
              MushafVerses._set(
                [MushafVerses._basmala(lines, line, family(1))],
                size,
                width,
                centred: true,
              ),
              null,
            ),
            VerseLine(:final pieces) => (
              _line(
                [
                  for (final (p, piece) in pieces.indexed) ...[
                    for (final word
                        in font == null ? piece.words : glyphs![i]![p].words)
                      (word, false),
                    if (piece.endsHere)
                      (
                        font == null
                            ? arabicIndicDigits(piece.verse)
                            : glyphs![i]![p].end!,
                        true,
                      ),
                  ],
                ],
                font,
                size,
                width,
                centred: opening,
              ),
              null,
            ),
          },
      ],
      suraNames,
      width,
    );
  }

  static List<_Token> _line(
    List<(String, bool)> texts,
    String? font,
    double size,
    double room, {
    required bool centred,
  }) {
    final words = [for (final (text, _) in texts) _Word(text, font)];
    final natural = words.fold(0.0, (sum, w) => sum + w.own) * size;
    final gaps = words.length - 1;
    final spaces = MushafVerses._spacesOf(words);
    final least = spaces.least * size;
    final needed = natural + least * gaps;
    // As on the reader's page: a full line runs edge to edge, a short one stands in the middle.
    final full = !centred && gaps > 0 && needed > room * 0.75;
    final fit = math.min(1.0, room / needed);
    final gap = full
        ? (room - natural * fit) / gaps
        : math.min(
            spaces.usual * size,
            (room - natural * fit) / math.max(1, gaps),
          );
    var right = full ? room : (room + natural * fit + gap * gaps) / 2;
    return [
      for (final (i, word) in words.indexed)
        () {
          final w = word.own * size * fit;
          final token = _Token(
            text: word.text,
            family: font,
            size: word.scale * size * fit,
            left: right - w,
            width: w,
            number: texts[i].$2,
          );
          right -= w + gap;
          return token;
        }(),
    ];
  }

  @override
  int get pageCount => 1;

  @override
  double heightOf(int page) => _rows.length * width * _pitch;

  /// The words and numbers of every line of verses (for tests).
  @visibleForTesting
  List<List<String>> get drawn => [
    for (final (tokens, sura) in _rows)
      if (sura == null) [for (final t in tokens) t.text],
  ];

  @override
  void paint(Canvas canvas, int page, Rect room, Color ink, Color number) {
    final pitch = width * _pitch;
    for (final (i, (tokens, sura)) in _rows.indexed) {
      final top = room.top + i * pitch;
      if (sura != null) {
        paintSuraBand(
          canvas,
          Rect.fromLTWH(room.left, top + pitch * 0.06, width, pitch * 0.88),
          sura,
          _suraNames,
          ink,
        );
      }
      for (final token in tokens) {
        token.paint(canvas, room.left, top + pitch / 2, ink, number);
      }
    }
  }
}

/// The band a sura opens with, its name in the mushaf's own lettering once that font is here.
void paintSuraBand(
  Canvas canvas,
  Rect band,
  int sura,
  String? suraNames,
  Color ink,
) {
  canvas
    ..save()
    ..translate(band.left, band.top);
  const SuraHeaderPainter(
    gold: Color(0xFFA9814B),
    wash: Color(0xFFF5EAD0),
    surface: Color(0xFFFFFDF6),
  ).paint(canvas, band.size);
  canvas.restore();
  final name = MushafVerses._painter(
    suraNames == null
        ? 'سورة ${SuraNames.arabic(sura)}'
        : MushafSuraHeader.nameGlyph(sura),
    suraNames,
    40,
    ink,
  );
  final scale = math.min(
    band.width * SuraHeaderPainter.cartoucheShare * 0.72 / name.width,
    band.height * (suraNames == null ? 0.62 : 0.76) / name.height,
  );
  canvas
    ..save()
    ..translate(band.center.dx, band.center.dy)
    ..scale(scale);
  name
    ..paint(canvas, Offset(-name.width / 2, -name.height / 2))
    ..dispose();
  canvas.restore();
}

/// A word, measured at size 1; or a verse's number together with the word [before] it.
class _Word {
  _Word(this.text, this.family, {this.before})
    : isNumber = before != null,
      scale = family == null ? MushafVerses._bundled : 1 {
    final painter = MushafVerses._painter(
      text,
      family,
      _measured * scale,
      const Color(0xFF000000),
    );
    own = painter.width / _measured;
    painter.dispose();
  }

  static const _measured = 50.0;

  final String text;
  final String? family;
  final _Word? before;
  final bool isNumber;
  final double scale;
  late final double own;

  double get lead => !isNumber
      ? 0
      : (family == null ? MushafVerses._loose : MushafVerses._own).usual;
  double get width => own + lead + (before?.width ?? 0);
}

class _Token {
  const _Token({
    required this.text,
    required this.family,
    required this.size,
    required this.left,
    required this.width,
    required this.number,
  });

  final String text;

  /// The page's own font; null for the bundled one.
  final String? family;
  final double size;
  final double left;
  final double width;
  final bool number;

  /// Draws it [left] into a line that begins at [start] and has its middle at [middle].
  void paint(
    Canvas canvas,
    double start,
    double middle,
    Color ink,
    Color numbers,
  ) {
    // The page fonts are drawn a hair light for a picture: a fine edge gives them the weight of
    // ink on paper.
    for (final edge in [0.0, if (family != null) size * 0.009]) {
      final painter = MushafVerses._painter(
        text,
        family,
        size,
        number ? numbers : ink,
        edge: edge,
      );
      painter
        ..paint(canvas, Offset(start + left, middle - painter.height / 2))
        ..dispose();
    }
  }
}
