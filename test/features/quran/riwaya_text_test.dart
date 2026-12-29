import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/quran_wiring.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/data/bundled_riwaya_source.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// Placeholder words, **not Quran text**.
RiwayaText _parse(String source, {int places = 3, int verses = 3}) =>
    RiwayaText.parse(
      QuranRiwaya.warsh,
      source,
      expectedPlaces: places,
      expectedVerses: verses,
    );

Future<ByteData> _file(String path) async =>
    ByteData.sublistView(Uint8List.fromList(File(path).readAsBytesSync()));

void main() {
  test('a verse can end inside another, or go on into the next', () {
    final text = _parse('# notice\n1|2|ا ب #1 ج #2\n2|1|د\n2|2|ه #1\n');
    expect(text.partsOf(const VerseRef(1, 1)), isEmpty);
    expect(text.partsOf(const VerseRef(1, 2)), const [
      RiwayaPart('ا ب', 1),
      RiwayaPart('ج', 2),
    ]);
    expect(text.partsOf(const VerseRef(2, 1)), const [
      RiwayaPart('د', null, verse: 1),
    ]);
    expect(text.numberOf(const VerseRef(1, 2)), 1);
    expect(text.numberOf(const VerseRef(2, 1)), 1);
    expect(text.numberOf(const VerseRef(2, 2)), 1);
    expect(text.numberOf(const VerseRef(9, 9)), isNull);
    expect(text.placeOf(1, 2), const VerseRef(1, 2));
    expect(text.placeOf(2, 1), const VerseRef(2, 1));
    expect(text.placeOf(2, 2), isNull);
  });

  test('its own verses are whole, by its own count', () {
    final own = _parse('1|2|ا ب #1 ج #2\n2|1|د\n2|2|ه #1\n').ownVerses;
    expect([for (final v in own.sura(1)) v.text], ['ا ب', 'ج']);
    expect([for (final v in own.sura(2)) v.text], ['د ه']);
    expect(own.verse(2, 1).number, 1);
  });

  for (final riwaya in [QuranRiwaya.warsh, QuranRiwaya.qalun]) {
    test('no word of ${riwaya.name} is lost in its own verses', () {
      final source = File(
        'assets/quran/quran-${riwaya.name}.txt',
      ).readAsStringSync();
      final own = RiwayaText.parse(riwaya, source).ownVerses;
      expect(own.totalVerses, RiwayaText.verseCount);
      final words = [
        for (final line in source.split('\n'))
          if (line.isNotEmpty && !line.startsWith('#'))
            line.split('|').last.replaceAll(RegExp(r' ?#\d+'), '').trim(),
      ].where((line) => line.isNotEmpty).join(' ');
      expect(
        [
          for (var s = 1; s <= own.suraTotal; s++)
            for (final verse in own.sura(s)) verse.text,
        ].join(' '),
        words,
      );
    });
  }

  test('a damaged file is refused', () {
    for (final (source, places, verses) in [
      ('1|2|ا #1\n1|4|ب #2\n', 2, 2), // a place missing
      ('1|2|ا #1\n1|3|ب #3\n', 2, 2), // a number missing
      ('1|2|ا #1\n3|1|ب #1\n', 2, 2), // a sura missing
      ('1|2|ا #1\n', 2, 1), // short
      ('1|2|ا #1\nب\n', 1, 1), // not a verse
    ]) {
      expect(
        () => _parse(source, places: places, verses: verses),
        throwsFormatException,
        reason: source,
      );
    }
  });

  test(
    'a file that is missing, or not the recorded one, is not read',
    () async {
      for (final source in [
        BundledRiwayaSource(files: const {}, loadAsset: _file),
        BundledRiwayaSource(
          files: const {
            QuranRiwaya.warsh: QuranFile(
              assetPath: 'nowhere.txt',
              byteLength: 1,
              fingerprint: '',
            ),
          },
          loadAsset: _file,
        ),
        BundledRiwayaSource(
          files: {QuranRiwaya.warsh: bundledRiwayaFiles[QuranRiwaya.warsh]!},
          loadAsset: (_) => _file(bundledQuranFile.assetPath),
        ),
      ]) {
        await expectLater(
          source.load(QuranRiwaya.warsh),
          throwsA(isA<QuranUnavailable>()),
        );
      }
    },
  );

  for (final MapEntry(key: riwaya, value: file) in bundledRiwayaFiles.entries) {
    group('the bundled ${riwaya.name}', () {
      late RiwayaText text;
      late QuranText hafs;

      setUpAll(() async {
        text = await BundledRiwayaSource(
          files: bundledRiwayaFiles,
          loadAsset: _file,
        ).load(riwaya);
        hafs = await BundledQuranSource(
          file: bundledQuranFile,
          loadAsset: _file,
        ).load();
      });

      test('has words in every place but the basmala, and all its verses', () {
        var ends = 0;
        for (var sura = 1; sura <= 114; sura++) {
          for (final verse in hafs.sura(sura)) {
            final parts = text.partsOf(VerseRef(sura, verse.number));
            expect(parts.isEmpty, sura == 1 && verse.number == 1);
            ends += parts.where((p) => p.number != null).length;
          }
          // No sura leaves a verse unfinished.
          expect(
            text.partsOf(VerseRef(sura, hafs.versesIn(sura))).last.number,
            isNotNull,
          );
        }
        expect(ends, RiwayaText.verseCount);
      });

      test('its recordings have the verses of its text, each with a place', () {
        for (var sura = 1; sura <= 114; sura++) {
          final verses = RecitationSizes.versesIn(sura, riwaya);
          expect(text.placeOf(sura, verses + 1), isNull, reason: '$sura');
          var before = 0;
          for (var number = 1; number <= verses; number++) {
            final place = text.placeOf(sura, number)!;
            expect(place.verse, greaterThanOrEqualTo(before));
            before = place.verse;
          }
        }
      });

      test('is shown as it is in the file', () {
        final lines = const LineSplitter()
            .convert(File(file.assetPath).readAsStringSync())
            .where((l) => !l.startsWith('#'));
        for (final line in lines) {
          final [sura, verse, words] = line.split('|');
          final parts = text.partsOf(
            VerseRef(int.parse(sura), int.parse(verse)),
          );
          expect(
            [
              for (final part in parts) ...[
                if (part.words.isNotEmpty) part.words,
                if (part.number != null) '#${part.number}',
              ],
            ].join(' '),
            words,
          );
          // The numbers are drawn from the verse ends, never from a word.
          expect(
            parts.map((p) => p.words).join(),
            isNot(matches(RegExp('[\u0660-\u0669]'))),
            reason: '$sura:$verse',
          );
        }
      });
    });
  }
}
