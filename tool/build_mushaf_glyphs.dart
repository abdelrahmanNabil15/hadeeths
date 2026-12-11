// Writes, for the QCF V2 rendering of the 15-line Madinah mushaf (King Fahd Complex, 1421H print):
//
// - `assets/quran/mushaf-qcf-v2-glyphs.txt`: every verse line of every page as the glyphs of that
//   page's own QCF V2 font (one glyph, or a few, per word, and the verse's end ornament with its
//   number). Line for line the same as `assets/quran/mushaf-madinah-lines.txt`: the same verses in
//   the same order on the same lines, ending on the same lines; the build stops if any line differs.
// - `lib/features/quran/data/qcf_font_manifest.dart`: the exact size and fingerprint of each of the
//   604 page fonts and of the sura-name font, as served by Quran.com's CDN. The app downloads a font
//   only when a page needs it, and uses it only if it is exactly the one recorded here.
//
// Source: the public Quran.com API v4 (`/verses/by_page/<n>?mushaf=1&words=true`, each word's
// `code_v2`, `v2_page` and `line_v2`) and its font CDN (static.qurancdn.com). The fonts are the King
// Fahd Complex's QCF V2 fonts; they are never bundled or changed, only fetched and checked.
//
// Run:
//   dart run tool/build_mushaf_glyphs.dart <cache-dir>
//
// Pages and fonts already in <cache-dir> are not fetched again.
//
// Output lines of the glyphs file, `#` lines are comments:
//   page|line|<seg>;<seg>;...     seg = sura:verse:<e|->:<word glyphs, space separated>:<end glyph>
// The end glyph is empty unless the verse ends on this line (`e`).
import 'dart:convert';
import 'dart:io';

import 'package:mynewapp/core/integrity/fingerprint.dart';

const _pageCount = 604;
const _fontBase = 'https://static.qurancdn.com/fonts/quran';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tool/build_mushaf_glyphs.dart <cache-dir>');
    exit(64);
  }
  final cache = Directory(args.single)..createSync(recursive: true);
  final client = HttpClient()..userAgent = 'mushaf-glyphs-builder';

  // 1. The words of every page, with their glyphs.
  final pages = <int, List<Map<String, dynamic>>>{};
  for (var page = 1; page <= _pageCount; page++) {
    final file = File('${cache.path}/g${page.toString().padLeft(3, '0')}.json');
    if (!file.existsSync()) {
      file.writeAsStringSync(jsonEncode(await _fetchPage(client, page)));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    pages[page] = (jsonDecode(file.readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
  }

  // Every verse once, in order (a verse that runs onto the next page is listed on both).
  final verses = <String, List<Map<String, dynamic>>>{};
  for (var page = 1; page <= _pageCount; page++) {
    for (final verse in pages[page]!) {
      verses.putIfAbsent(
        verse['k'] as String,
        () => (verse['w'] as List).cast<Map<String, dynamic>>(),
      );
    }
  }

  // 2. Each line's segments, placed exactly as tool/build_mushaf_lines.dart places the text.
  final lineSegs = <(int, int), List<_Seg>>{};
  for (final MapEntry(key: key, value: words) in verses.entries) {
    final [sura, number] = key.split(':').map(int.parse).toList();
    (int, int)? lastWordSlot;
    for (final word in words) {
      var slot = (word['p'] as int, word['l'] as int);
      // A rub el-hizb sign comes as its own glyph before the word, a space apart.
      final glyphs = (word['g'] as String).trim().split(RegExp(r'\s+'));
      if (glyphs.any((g) => g.isEmpty || RegExp(r'[|;:]').hasMatch(g))) {
        throw StateError('$key: unusable glyph "${word['g']}"');
      }
      if (word['c'] == 'end') {
        if (lastWordSlot != null && _before(slot, lastWordSlot)) {
          slot = lastWordSlot;
        }
        final segs = lineSegs.putIfAbsent(slot, () => []);
        if (segs.isEmpty || !segs.last.isVerse(sura, number)) {
          segs.add(_Seg(sura, number));
        }
        if (glyphs.length != 1) throw StateError('$key: odd end glyph');
        segs.last.end = glyphs.single;
        continue;
      }
      lastWordSlot = slot;
      final segs = lineSegs.putIfAbsent(slot, () => []);
      if (segs.isEmpty || !segs.last.isVerse(sura, number)) {
        segs.add(_Seg(sura, number));
      }
      segs.last.words.addAll(glyphs);
    }
  }

  // 3. The same lines as the bundled text, verse for verse.
  var checked = 0;
  for (final row in File(
    'assets/quran/mushaf-madinah-lines.txt',
  ).readAsLinesSync()) {
    if (row.isEmpty || row.startsWith('#')) continue;
    final [page, line, kind, payload] = row.split('|');
    final slot = (int.parse(page), int.parse(line));
    final segs = lineSegs[slot];
    if (kind != 'a') {
      if (segs != null) throw StateError('$slot: glyphs on a $kind line');
      continue;
    }
    if (segs == null) throw StateError('$slot: no glyphs');
    final expected = [
      for (final seg in payload.split(';')) seg.split(':').take(3).join(':'),
    ];
    final actual = [
      for (final seg in segs)
        '${seg.sura}:${seg.verse}:${seg.end == null ? '-' : 'e'}',
    ];
    if (expected.join(';') != actual.join(';')) {
      throw StateError('$slot: text has $expected, glyphs have $actual');
    }
    checked++;
  }
  if (checked != lineSegs.length) {
    throw StateError('${lineSegs.length - checked} glyph lines the text lacks');
  }

  final out = StringBuffer()
    ..writeln(
      '# The 15-line Madinah mushaf (KFGQPC, 1421H print) as QCF V2 page-font glyphs, line by',
    )
    ..writeln(
      '# line. From the Quran.com API v4, ${_today()}. Matches mushaf-madinah-lines.txt line',
    )
    ..writeln(
      '# for line. Written by tool/build_mushaf_glyphs.dart; do not edit by hand.',
    );
  final slots = lineSegs.keys.toList()
    ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  for (final slot in slots) {
    out.writeln(
      '${slot.$1}|${slot.$2}|${lineSegs[slot]!.map((s) => s.encode()).join(';')}',
    );
  }
  File('assets/quran/mushaf-qcf-v2-glyphs.txt').writeAsStringSync('$out');
  stdout.writeln('wrote $checked glyph lines');

  // 4. The fonts: size and fingerprint of each, as served.
  final fonts = <(String, String)>[
    for (var page = 1; page <= _pageCount; page++)
      ('p$page', '$_fontBase/hafs/v2/ttf/p$page.ttf'),
    ('sura_names', '$_fontBase/surah-names/v2/sura_names.ttf'),
  ];
  final manifest = StringBuffer()
    ..writeln(
      '// GENERATED by tool/build_mushaf_glyphs.dart on ${_today()}; do not edit by hand.',
    )
    ..writeln(
      '// The exact QCF V2 fonts (King Fahd Complex) the app accepts from Quran.com\'s CDN: each',
    )
    ..writeln(
      '// downloaded font is used only if its size and fingerprint are the ones recorded here.',
    )
    ..writeln()
    ..writeln(
      "import 'package:mynewapp/features/quran/data/qcf_font_files.dart';",
    )
    ..writeln()
    ..writeln('/// The 604 page fonts, page 1 first.')
    ..writeln('const qcfPageFonts = <QcfFontFile>[');
  String? suraNames;
  for (final (name, url) in fonts) {
    final file = File('${cache.path}/$name.ttf');
    if (!file.existsSync()) {
      file.writeAsBytesSync(await _fetchBytes(client, Uri.parse(url)));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final bytes = file.readAsBytesSync();
    final entry =
        "QcfFontFile(url: '$url', byteLength: ${bytes.length}, fingerprint: '${fingerprint(bytes)}')";
    if (name == 'sura_names') {
      suraNames = entry;
    } else {
      manifest.writeln('  $entry,');
    }
  }
  manifest
    ..writeln('];')
    ..writeln()
    ..writeln(
      '/// The sura-name font: each sura\'s name, with the word "sura", as one calligraphic glyph.',
    )
    ..writeln('const qcfSuraNamesFont = $suraNames;');
  File(
    'lib/features/quran/data/qcf_font_manifest.dart',
  ).writeAsStringSync('$manifest');
  client.close();
  stdout.writeln('wrote ${fonts.length} font records');
}

class _Seg {
  _Seg(this.sura, this.verse);

  final int sura;
  final int verse;
  final words = <String>[];
  String? end;

  bool isVerse(int s, int v) => sura == s && verse == v;

  String encode() =>
      '$sura:$verse:${end == null ? '-' : 'e'}:${words.join(' ')}:${end ?? ''}';
}

String _today() => DateTime.now().toUtc().toIso8601String().substring(0, 10);

Future<List<Map<String, dynamic>>> _fetchPage(
  HttpClient client,
  int page,
) async {
  final uri = Uri.https('api.quran.com', '/api/v4/verses/by_page/$page', {
    'mushaf': '1',
    'words': 'true',
    'per_page': '300',
    'word_fields': 'code_v2,line_v2,v2_page,char_type_name',
  });
  final body =
      jsonDecode(utf8.decode(await _fetchBytes(client, uri)))
          as Map<String, dynamic>;
  return [
    for (final v in (body['verses'] as List).cast<Map<String, dynamic>>())
      {
        'k': v['verse_key'],
        'w': [
          for (final w in (v['words'] as List).cast<Map<String, dynamic>>())
            {
              'g': w['code_v2'],
              'c': w['char_type_name'],
              'l': w['line_v2'],
              'p': w['v2_page'],
            },
        ],
      },
  ];
}

Future<List<int>> _fetchBytes(HttpClient client, Uri uri) async {
  for (var attempt = 0; ; attempt++) {
    try {
      final response = await (await client.getUrl(uri)).close();
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode} $uri');
      }
      final bytes = <int>[];
      await response.forEach(bytes.addAll);
      return bytes;
    } on Object {
      if (attempt == 4) rethrow;
      await Future<void>.delayed(Duration(seconds: 2 + attempt * 3));
    }
  }
}

bool _before((int, int) a, (int, int) b) =>
    a.$1 < b.$1 || (a.$1 == b.$1 && a.$2 < b.$2);
