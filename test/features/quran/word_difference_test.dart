import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/quran_wiring.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/data/bundled_riwaya_source.dart';
import 'package:mynewapp/features/quran/data/quran_content_dtos.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

Future<ByteData> _file(String path) async =>
    ByteData.sublistView(Uint8List.fromList(File(path).readAsBytesSync()));

/// Placeholder words, **not Quran text**.
RiwayaText _parse(String source, String differences) => RiwayaText.parse(
  QuranRiwaya.warsh,
  source,
  differences: differences,
  expectedPlaces: 3,
  expectedVerses: 3,
);

void main() {
  const source = '1|2|ا ب #1 ج #2\n2|1|د ۖ ذ\n2|2|ه و #1\n';

  test('a word is read with what Hafs has in its place', () {
    final text = _parse(source, '# notice\n1|2|0r 2b@3+1\n2|2|1b@0#4+1~2\n');
    expect(text.differencesOf(const VerseRef(2, 1)), isEmpty);
    expect(text.differencesOf(const VerseRef(1, 2)), const [
      WordDifference(word: 0, change: WordChange.word, hafs: WordSpan(0)),
      WordDifference(word: 2, change: WordChange.sound, hafs: WordSpan(3, 1)),
    ]);
    expect(text.differencesOf(const VerseRef(2, 2)), const [
      WordDifference(
        word: 1,
        change: WordChange.sound,
        hafs: WordSpan(0),
        heard: WordSpan(4, 1),
        hafsHeard: WordSpan(2),
      ),
    ]);
  });

  test("a word is heard by its reading's own verses", () {
    final text = _parse(source, '1|2|1r 2b\n2|1|1r\n2|2|0r 1r#7\n');
    (VerseRef, WordSpan) at(int sura, int verse, int i) {
      final place = VerseRef(sura, verse);
      return text.heardAt(place, text.differencesOf(place)[i]);
    }

    expect(at(1, 2, 0), (const VerseRef(1, 1), const WordSpan(2)));
    expect(at(1, 2, 1), (const VerseRef(1, 2), const WordSpan(1)));
    // The pause mark is not a word, and the verse goes on into the next place.
    expect(at(2, 1, 0), (const VerseRef(2, 1), const WordSpan(2)));
    expect(at(2, 2, 0), (const VerseRef(2, 1), const WordSpan(3)));
    expect(at(2, 2, 1), (const VerseRef(2, 1), const WordSpan(7)));
  });

  test('a damaged file is refused', () {
    for (final bad in ['1|2|0x', '1|2|', '1|0r', '1|2|3r', '1|9|0r']) {
      expect(() => _parse(source, bad), throwsFormatException, reason: bad);
    }
  });

  test('the times of words are read, the longest of one said again', () {
    expect(
      wordTimesFromJson({
        'data': {
          'surah': 2,
          'words': [
            [1, 1, 100, 200, 1],
            [1, 2, 200, 500, 1],
            [1, 2, 600, 700, 2],
          ],
        },
      }),
      {(1, 1): (100, 200), (1, 2): (200, 500)},
    );
    for (final bad in [
      <Object?>[],
      [
        [1, 1, 200, 200, 1],
      ],
    ]) {
      expect(
        () => wordTimesFromJson({
          'data': {'words': bad},
        }),
        throwsFormatException,
      );
    }
  });

  for (final riwaya in [QuranRiwaya.warsh, QuranRiwaya.qalun]) {
    group('the bundled ${riwaya.name}', () {
      late RiwayaText text;
      late QuranText hafs;

      setUpAll(() async {
        text = await BundledRiwayaSource(
          files: bundledRiwayaFiles,
          differences: bundledRiwayaDifferences,
          loadAsset: _file,
        ).load(riwaya);
        hafs = await BundledQuranSource(
          file: bundledQuranFile,
          loadAsset: _file,
        ).load();
      });

      List<String> words(VerseRef place) => [
        for (final part in text.partsOf(place))
          ...WordDifference.wordsOf(part.words),
      ];

      test('has a word of Hafs beside every word, never the same one', () {
        final marked = <VerseRef, int>{};
        for (var sura = 1; sura <= 114; sura++) {
          for (final verse in hafs.sura(sura)) {
            final place = VerseRef(sura, verse.number);
            var count = WordDifference.wordsOf(verse.text).length;
            if (verse.number == 1 && sura != 1 && sura != 9) count -= 4;
            for (final word in text.differencesOf(place)) {
              expect(word.word, lessThan(words(place).length));
              expect(word.hafs.first + word.hafs.more, lessThan(count));
              expect(text.heardAt(place, word).$2.first, greaterThan(0));
              marked[place] = (marked[place] ?? 0) + 1;
            }
          }
        }
        expect(marked.length, greaterThan(1000));
      });

      test('marks the well-known words', () {
        WordChange? at(int sura, int verse, int word) => text
            .differencesOf(VerseRef(sura, verse))
            .where((w) => w.word == word)
            .firstOrNull
            ?.change;
        // (1:4), and the second of the two in (2:9).
        expect(at(1, 4, 0), WordChange.word);
        expect(at(2, 9, 5), WordChange.word);
        expect(at(2, 9, 0), isNull);
        // (2:3): only Warsh eases its hamza.
        expect(
          at(2, 3, 1),
          riwaya == QuranRiwaya.warsh ? WordChange.sound : isNull,
        );
        // (2:29): only Qalun does not move the ha.
        final huwa = words(
          const VerseRef(2, 29),
        ).indexWhere((w) => w.startsWith('وَه'));
        expect(
          at(2, 29, huwa),
          riwaya == QuranRiwaya.qalun ? WordChange.sound : isNull,
        );
      });

      test('says that no scholar has reviewed it', () {
        final head = const LineSplitter()
            .convert(
              File(
                bundledRiwayaDifferences[riwaya]!.assetPath,
              ).readAsStringSync(),
            )
            .take(2)
            .join();
        expect(head, contains('NOT YET REVIEWED'));
      });
    });
  }
}
