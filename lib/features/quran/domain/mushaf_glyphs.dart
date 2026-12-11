import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

/// The words of one verse on one line of a page, as glyphs of that page's own QCF V2 font (the King
/// Fahd Complex's page-by-page font of the 1421H Madinah mushaf): one glyph, or a few, per word.
/// [end] is the verse's end ornament with its number, when the verse ends on this line.
///
/// The glyphs are private-use characters: they draw the printed words only in their page's font,
/// and mean nothing anywhere else, so the words' text (for screen readers, search, copying) is
/// always taken from the matching [VersePiece].
class GlyphPiece {
  const GlyphPiece({
    required this.sura,
    required this.verse,
    required this.words,
    required this.end,
  });

  final int sura;
  final int verse;
  final List<String> words;
  final String? end;

  VerseRef get ref => VerseRef(sura, verse);
}

/// Every verse line of the 604 pages as QCF V2 glyphs, line for line the same as [MushafLines].
class MushafGlyphs {
  MushafGlyphs._(this._pages);

  /// Per page, per line: the line's pieces, or null for a sura-name or basmala line.
  final List<List<List<GlyphPiece>?>> _pages;

  /// The glyphs of each line of [page] (1 to 604), top to bottom; null for a line that is not
  /// verse text.
  List<List<GlyphPiece>?> page(int page) {
    RangeError.checkValueInInterval(page, 1, _pages.length, 'page');
    return _pages[page - 1];
  }

  /// The glyphs of al-Fatihah's first verse (without its number) in page 1's font: the basmala,
  /// drawn in that font wherever a sura opens with it.
  List<String> get basmala {
    for (final line in page(1)) {
      final first = line?.first;
      if (first != null && first.sura == 1 && first.verse == 1) {
        return first.words;
      }
    }
    throw StateError('page 1 has no 1:1');
  }

  /// Reads `assets/quran/mushaf-qcf-v2-glyphs.txt` (see `tool/build_mushaf_glyphs.dart` for its
  /// format) and checks it against [lines]: every verse line must hold the same verses, in the
  /// same order, ending on the same line, and every other line no glyphs at all. Anything else is
  /// refused with a [FormatException], so a page is never drawn with another page's words.
  factory MushafGlyphs.parse(String source, MushafLines lines) {
    final pages = [
      for (var p = 1; p <= lines.pages; p++)
        List<List<GlyphPiece>?>.filled(lines.page(p).length, null),
    ];
    var lineNumber = 0;
    for (final raw in source.split('\n')) {
      lineNumber++;
      final row = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
      if (row.isEmpty || row.startsWith('#')) continue;
      Never fail(String why) =>
          throw FormatException('line $lineNumber: $why', row);
      final parts = row.split('|');
      if (parts.length != 3) fail('expected 3 fields');
      final page = int.tryParse(parts[0]);
      final line = int.tryParse(parts[1]);
      if (page == null || page < 1 || page > pages.length) fail('bad page');
      if (line == null || line < 1 || line > pages[page - 1].length) {
        fail('bad line');
      }
      if (pages[page - 1][line - 1] != null) fail('line given twice');
      final text = lines.page(page)[line - 1];
      if (text is! VerseLine) fail('glyphs on a line that is not verse text');
      final pieces = <GlyphPiece>[];
      for (final seg in parts[2].split(';')) {
        final fields = seg.split(':');
        if (fields.length != 5) fail('bad piece "$seg"');
        final sura = int.tryParse(fields[0]);
        final verse = int.tryParse(fields[1]);
        final ends = fields[2] == 'e';
        final words = fields[3].isEmpty
            ? const <String>[]
            : fields[3].split(' ');
        if (sura == null ||
            verse == null ||
            (!ends && fields[2] != '-') ||
            ends != fields[4].isNotEmpty ||
            (words.isEmpty && !ends) ||
            words.any((w) => w.isEmpty)) {
          fail('bad piece "$seg"');
        }
        pieces.add(
          GlyphPiece(
            sura: sura,
            verse: verse,
            words: words,
            end: ends ? fields[4] : null,
          ),
        );
      }
      final expected = text.pieces;
      if (expected.length != pieces.length) fail('not the text\'s verses');
      for (var i = 0; i < pieces.length; i++) {
        final (a, b) = (expected[i], pieces[i]);
        if (a.sura != b.sura ||
            a.verse != b.verse ||
            a.endsHere != (b.end != null) ||
            a.words.isEmpty != b.words.isEmpty) {
          fail('not the text\'s verses');
        }
      }
      pages[page - 1][line - 1] = pieces;
    }
    for (var p = 0; p < pages.length; p++) {
      final text = lines.page(p + 1);
      for (var l = 0; l < text.length; l++) {
        if (text[l] is VerseLine && pages[p][l] == null) {
          throw FormatException('page ${p + 1} line ${l + 1} has no glyphs');
        }
      }
    }
    return MushafGlyphs._(pages);
  }
}

/// How long the reader holds a page's text back for its QCF V2 fonts before setting it in the bundled
/// font instead. A font kept on the phone is ready well within it; a first download usually is not.
/// A loading timeout, not an animation.
const mushafFontPatience = Duration(milliseconds: 700);

/// The fonts the glyphs are drawn in, fetched when first needed and kept on the device. Every font
/// is checked to be exactly the expected one before it is used; until a page's font is ready (or
/// when it cannot be had, offline for instance) the page is set in the bundled Unicode font.
abstract interface class MushafPageFonts {
  /// The family name of [page]'s font if it is already loaded, else null (and nothing is fetched).
  String? loadedPageFamily(int page);

  /// Loads [page]'s font (from the device, or fetched once) and gives its family name. Fails when
  /// it cannot be had or is not the expected file.
  Future<String> loadPage(int page);

  /// The sura-name font's family if it is already loaded, else null.
  String? get loadedSuraNamesFamily;

  /// Loads the sura-name font, as [loadPage] does.
  Future<String> loadSuraNames();
}
