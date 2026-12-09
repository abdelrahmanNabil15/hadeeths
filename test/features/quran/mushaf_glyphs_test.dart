import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/quran_wiring.dart';
import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/features/quran/data/bundled_mushaf_lines_source.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/data/qcf_font_manifest.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';

void main() {
  final lines = MushafLines.parse(
    File(bundledMushafLinesFile.assetPath).readAsStringSync(),
  );
  final glyphBytes = File(bundledMushafGlyphsFile.assetPath).readAsBytesSync();
  final glyphs = MushafGlyphs.parse(utf8.decode(glyphBytes), lines);

  test('the bundled glyphs file is exactly the one recorded', () {
    expect(glyphBytes.length, bundledMushafGlyphsFile.byteLength);
    expect(fingerprint(glyphBytes), bundledMushafGlyphsFile.fingerprint);
  });

  test('every verse line has glyphs, every other line none', () {
    for (var page = 1; page <= 604; page++) {
      final text = lines.page(page);
      final drawn = glyphs.page(page);
      expect(drawn, hasLength(text.length), reason: 'page $page');
      for (var i = 0; i < text.length; i++) {
        expect(drawn[i] != null, text[i] is VerseLine, reason: '$page:$i');
      }
    }
  });

  test('each line holds the same verses as the text, ending alike', () {
    for (var page = 1; page <= 604; page++) {
      final text = lines.page(page);
      final drawn = glyphs.page(page);
      for (var i = 0; i < text.length; i++) {
        final line = text[i];
        if (line is! VerseLine) continue;
        expect(
          [for (final g in drawn[i]!) '${g.ref}:${g.end != null}'],
          [for (final p in line.pieces) '${p.ref}:${p.endsHere}'],
          reason: 'page $page line ${i + 1}',
        );
      }
    }
  });

  test('every glyph is a private-use character of the page font', () {
    for (var page = 1; page <= 604; page++) {
      for (final line in glyphs.page(page)) {
        for (final piece in line ?? const <GlyphPiece>[]) {
          for (final glyph in [...piece.words, ?piece.end]) {
            for (final rune in glyph.runes) {
              expect(
                rune >= 0xE000 && rune <= 0xF8FF ||
                    rune >= 0xFB50 && rune <= 0xFEFF,
                isTrue,
                reason: 'page $page: U+${rune.toRadixString(16)}',
              );
            }
          }
        }
      }
    }
  });

  test('the basmala is al-Fatihah\'s first verse in page 1\'s font', () {
    expect(glyphs.basmala, isNotEmpty);
    expect(glyphs.basmala, glyphs.page(1)[1]!.single.words);
  });

  test('refuses glyphs that do not match the text', () {
    final source = utf8.decode(glyphBytes);
    // Page 3's first line given as the next verse.
    final row = RegExp(r'\n3\|1\|2:(\d+):').firstMatch(source)!;
    final moved = source.replaceFirst(
      row.group(0)!,
      '\n3|1|2:${int.parse(row.group(1)!) + 1}:',
    );
    expect(moved, isNot(source));
    expect(
      () => MushafGlyphs.parse(moved, lines),
      throwsA(isA<FormatException>()),
    );
    // A verse line left out.
    final missing = source.replaceFirst(RegExp(r'\n3\|1\|[^\n]*'), '');
    expect(
      () => MushafGlyphs.parse(missing, lines),
      throwsA(isA<FormatException>()),
    );
  });

  test('the font manifest lists the 604 page fonts in order', () {
    expect(qcfPageFonts, hasLength(604));
    for (var page = 1; page <= 604; page++) {
      final font = qcfPageFonts[page - 1];
      expect(font.url, endsWith('/hafs/v2/ttf/p$page.ttf'));
      expect(font.url, startsWith('https://'));
      expect(font.byteLength, greaterThan(10000));
      expect(font.fingerprint, hasLength(16));
    }
    expect(qcfSuraNamesFont.url, endsWith('/surah-names/v2/sura_names.ttf'));
  });

  group('BundledMushafLinesSource with glyphs', () {
    Future<ByteData> fromDisk(String path) async =>
        ByteData.sublistView(Uint8List.fromList(File(path).readAsBytesSync()));

    test('attaches the verified glyphs to the lines', () async {
      final source = BundledMushafLinesSource(
        file: bundledMushafLinesFile,
        glyphFile: bundledMushafGlyphsFile,
        loadAsset: fromDisk,
      );
      final loaded = await source.load();
      expect(loaded.glyphs, isNotNull);
      expect(loaded.glyphs!.page(604), hasLength(15));
    });

    test(
      'a glyphs file that is not the verified one is left out, the lines kept',
      () async {
        final source = BundledMushafLinesSource(
          file: bundledMushafLinesFile,
          glyphFile: const QuranFile(
            assetPath: 'assets/quran/mushaf-qcf-v2-glyphs.txt',
            byteLength: 1,
            fingerprint: '0',
          ),
          loadAsset: fromDisk,
        );
        final loaded = await source.load();
        expect(loaded.pages, 604);
        expect(loaded.glyphs, isNull);
      },
    );
  });
}
