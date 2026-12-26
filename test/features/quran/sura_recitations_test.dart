import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/features/quran/data/file_recitation_library.dart';
import 'package:mynewapp/features/quran/data/mp3_layout.dart';
import 'package:mynewapp/features/quran/data/quran_content_dtos.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitation_list.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// 128 kilobits a second at 48 kHz: 384 bytes and 24 ms a frame. Each says which one it is.
Uint8List _frames(int count, {int rate = 0x94, String? info}) {
  final frames = BytesBuilder();
  for (var i = 0; i < count; i++) {
    final frame = Uint8List(384)..setAll(0, [0xFF, 0xFB, rate, 0]);
    if (i == 0 && info != null) frame.setAll(36, info.codeUnits);
    frame[100] = i;
    frames.add(frame);
  }
  return frames.toBytes();
}

/// Where the loudness of each half and channel of a frame of [_frames] is, in bits.
const _gains = [73, 132, 191, 250];

int _loudness(Uint8List bytes, int frame, int gain) {
  var value = 0;
  for (var bit = gain; bit < gain + 8; bit++) {
    value = value << 1 | bytes[frame * 384 + bit ~/ 8] >> (7 - bit % 8) & 1;
  }
  return value;
}

/// [_frames] as loud as one another, each beginning [reach] bytes back in the ones before it.
Uint8List _loud(int count, {required int reach}) {
  final bytes = _frames(count);
  for (var frame = 0; frame < count; frame++) {
    bytes[frame * 384 + 4] = reach >> 1;
    bytes[frame * 384 + 5] = (reach & 1) << 7;
    for (final gain in _gains) {
      for (var bit = 0; bit < 8; bit++) {
        if (200 >> (7 - bit) & 1 == 1) {
          bytes[frame * 384 + (gain + bit) ~/ 8] |= 128 >> (gain + bit) % 8;
        }
      }
    }
  }
  return bytes;
}

Uint8List _tag(int length) => Uint8List(length)
  ..setAll(0, 'ID3'.codeUnits)
  ..[8] = (length - 10) >> 7
  ..[9] = (length - 10) & 127;

class _Server implements HttpClientAdapter {
  _Server(this.file);

  final Uint8List file;
  final ranges = <String?>[];
  bool ignoresRanges = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    final range = options.headers['Range'] as String?;
    ranges.add(range);
    if (range == null || ignoresRanges) {
      return ResponseBody.fromBytes(file, 200);
    }
    final [from, to] = range.split('=').last.split('-').map(int.parse).toList();
    return ResponseBody.fromBytes(
      file.sublist(from, (to + 1).clamp(0, file.length)),
      206,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final file = Uri.parse('https://example.test/a//002.mp3');

  test('a piece goes with its address', () {
    final piece = AudioPiece(file, 280, 5110);
    expect('${piece.address}', 'https://example.test/a//002.mp3#t=280-5110');
    expect(AudioPiece.of(piece.address), piece);
    final words = AudioPiece(file, 280, 5110, words: true);
    expect(words.address, isNot(piece.address));
    expect(AudioPiece.of(words.address), words);
    expect(AudioPiece.of(file), isNull);
  });

  test('the suras left out are left out of the count', () {
    expect(RecitationSizes.versesOf(7), RecitationSizes.allVerses);
    final some = SuraRecitations.all.firstWhere((r) => r.missing.length == 2);
    expect(
      RecitationSizes.versesOf(some.id),
      some.missing.fold(
        RecitationSizes.allVerses,
        (sum, sura) => sum - RecitationSizes.versesIn(sura),
      ),
    );
    expect(SuraRecitations.has(7), isFalse);
  });

  test('a reciter of Warsh or Qalun recites by the Madani count', () {
    for (final riwaya in QuranRiwaya.values) {
      final whole = SuraRecitations.all.firstWhere(
        (r) => r.riwaya == riwaya && r.missing.isEmpty,
      );
      final hafs = riwaya == QuranRiwaya.hafs;
      expect(SuraRecitations.riwayaOf(whole.id), riwaya);
      expect(RecitationSizes.versesOf(whole.id), hafs ? 6236 : 6214);
      expect(RecitationSizes.versesBy(whole.id, 2), hafs ? 286 : 285);
    }
    expect(SuraRecitations.riwayaOf(7), QuranRiwaya.hafs);
  });

  test('the sizes of the suras add up to the whole, with some missing too', () {
    for (final recitation in SuraRecitations.all) {
      final id = recitation.id;
      final sum = [
        for (var sura = 1; sura <= RecitationSizes.suras; sura++)
          if (!recitation.missing.contains(sura))
            RecitationSizes.sura(id, sura)!,
      ].reduce((a, b) => a + b);
      expect(sum, closeTo(RecitationSizes.mushaf(id)!, 200));
    }
  });

  test('every line of the list can be read, and says something new', () {
    final all = SuraRecitations.all.toList();
    int lines(String list) => list.trim().split('\n').length;
    expect(
      all.length,
      lines(suraRecitationList) +
          lines(warshRecitationList) +
          lines(qalunRecitationList),
    );
    expect(all.length, greaterThan(200));
    final ways = <String>{};
    for (final r in all) {
      expect(r.id, greaterThan(SuraRecitations.firstId));
      expect(r.code, matches(RegExp(r'^[a-z-]+/r\d+$')));
      expect(r.arabic, matches(RegExp('^[\u0600-\u06FF ]+\$')));
      expect(r.latin, matches(RegExp(r'^[A-Za-z -]+$')));
      expect(r.style, isIn(['murattal', 'mujawwad', 'muallim']));
      expect(r.missing.every((s) => s >= 1 && s <= 114), isTrue);
      expect(r.missing.length, lessThan(114));
      expect(
        ways.add('${r.riwaya.name} ${r.latin} ${r.style}'),
        isTrue,
        reason: r.code,
      );
      expect(ReciterNames.arabic(r.latin), r.arabic, reason: r.code);
    }
  });

  group('the layout of an MP3', () {
    test('sound starts after the frame about the file', () {
      expect(Mp3Layout.read(_frames(12), offset: 50)!.start, 50);
      expect(
        Mp3Layout.read(_frames(12, info: 'Info'), offset: 50)!.start,
        50 + 384,
      );
    });

    test('one of many bitrates, or no MP3, cannot be cut', () {
      expect(Mp3Layout.read(_frames(12, info: 'Xing'), offset: 0), isNull);
      expect(
        Mp3Layout.read(
          Uint8List.fromList([..._frames(3), ..._frames(9, rate: 0xA4)]),
          offset: 0,
        ),
        isNull,
      );
      expect(Mp3Layout.read(Uint8List(5000), offset: 0), isNull);
    });

    test('words are whole, with what is around them coming in softly', () {
      final file = _loud(100, reach: 400);
      final layout = Mp3Layout.read(file, offset: 0)!;
      // From the 41st frame to the 50th.
      const from = 40 * 24, to = 50 * 24;
      final (first, last) = layout.wordsRange(from, to);
      expect(last, lessThan(file.length));
      final cut = layout.words(file.sublist(first, last + 1), first, from, to);
      expect(cut.length % 384, 0);
      final frames = {
        for (var i = 0; i < cut.length ~/ 384; i++)
          // Heard a frame after its place in the file.
          cut[i * 384 + 100] - 1: [
            for (final gain in _gains) _loudness(cut, i, gain),
          ],
      };
      final numbers = frames.keys.toList();
      expect(numbers, [for (var n = numbers.first; n <= numbers.last; n++) n]);
      for (final MapEntry(key: n, value: loudness) in frames.entries) {
        expect(loudness.toSet(), hasLength(1), reason: '$n');
      }
      int at(int n) => frames[n]!.first;
      for (var n = 40; n < 50; n++) {
        expect(at(n), 200, reason: '$n');
      }
      // The two frames the first one begins in are there, and not heard.
      expect(at(numbers[0]), 0);
      expect(at(numbers[1]), 0);
      expect(at(numbers[2]), inInclusiveRange(170, 185));
      for (var n = numbers[2]; n < 39; n++) {
        expect(at(n), lessThan(at(n + 1)), reason: '$n');
      }
      for (var n = 51; n < numbers.last; n++) {
        expect(at(n), greaterThan(at(n + 1)), reason: '$n');
      }
      expect(at(numbers.last), inInclusiveRange(176, 180));
    });

    test('words at either end of a file are had', () {
      final file = _loud(20, reach: 0);
      final layout = Mp3Layout.read(file, offset: 0)!;
      for (final (from, to) in [(0, 100), (400, 480)]) {
        final (first, last) = layout.wordsRange(from, to);
        final part = file.sublist(first, (last + 1).clamp(0, file.length));
        expect(layout.words(part, first, from, to), isNotEmpty);
      }
      expect(layout.words(Uint8List(900), 0, 0, 100), isEmpty);
    });

    test('only whole frames are kept', () {
      final layout = Mp3Layout.read(_frames(12), offset: 0)!;
      final cut = layout.whole(_frames(12).sublist(100, 384 * 5 + 7));
      expect(cut, hasLength(384 * 4));
      expect(cut[100], 1);
      expect(layout.whole(Uint8List(900)), isEmpty);
    });
  });

  group('a verse out of a long file', () {
    late Directory root;
    late _Server server;
    late FileRecitationLibrary library;
    const verse = VerseRef(2, 3);
    // From 240 ms, the tenth frame, to 480 ms, the twentieth.
    final source = AudioPiece(file, 240, 480).address;

    setUp(() async {
      root = Directory.systemTemp.createTempSync('pieces');
      server = _Server(
        Uint8List.fromList([..._tag(9000), ..._frames(200, info: 'Info')]),
      );
      library = FileRecitationLibrary(
        directory: () async => Directory('${root.path}/kept'),
        temporary: () async => Directory('${root.path}/borrowed'),
        dio: Dio()..httpClientAdapter = server,
      );
      await library.open();
    });
    tearDown(() => root.deleteSync(recursive: true));

    test('only its part is fetched, and the layout asked for once', () async {
      final kept = File.fromUri(await library.keep(100184, verse, source));
      final bytes = kept.readAsBytesSync();
      expect(bytes.length, inInclusiveRange(384 * 9, 384 * 10));
      // One frame on, for the one about the file.
      expect(bytes[100], 11);
      expect(library.isFrom(100184, verse, source), isTrue);
      expect(library.isFrom(100184, verse, file), isFalse);
      await library.keep(
        100184,
        const VerseRef(2, 4),
        AudioPiece(file, 480, 900).address,
      );
      expect(server.ranges, hasLength(3));
    });

    test('words out of a verse are fetched with what is around them', () async {
      final words = AudioPiece(file, 240, 480, words: true).address;
      final bytes = File.fromUri(
        await library.borrow(100184, verse, words),
      ).readAsBytesSync();
      expect(bytes.length % 384, 0);
      expect(bytes.length ~/ 384, inInclusiveRange(25, 32));
    });

    test('borrowed, it is not kept, and does not pile up', () async {
      final files = [
        for (var i = 1; i <= 6; i++)
          File.fromUri(await library.borrow(100184, VerseRef(2, i), source)),
      ];
      expect(library.kept, isEmpty);
      expect(files.map((f) => f.existsSync()), [
        false,
        false,
        true,
        true,
        true,
        true,
      ]);
      await library.open();
      expect(files.last.existsSync(), isFalse);
    });

    test('a tag longer than the first request is stepped over', () async {
      server = _Server(Uint8List.fromList([..._tag(15000), ..._frames(200)]));
      library.dio.httpClientAdapter = server;
      final bytes = File.fromUri(
        await library.borrow(100184, verse, source),
      ).readAsBytesSync();
      expect(bytes[100], 10);
    });

    test('a server that would send everything is refused', () async {
      server.ignoresRanges = true;
      await expectLater(
        library.borrow(100184, verse, source),
        throwsA(isA<Failure>()),
      );
    });
  });

  group("the source's answer", () {
    Iterable<String> pieces(List<List<int>> ayahs) => suraRecitationFromJson({
      'data': {'surah': 2, 'ayahs': ayahs},
    }, file).entries.map((e) => '${e.key} ${e.value.fragment}');

    test('a verse goes on until just before the next, but not through a long '
        'silence', () {
      expect(
        pieces([
          [0, 0, 2000],
          [1, 2100, 3000],
          [2, 3400, 9000],
          [3, 12000, 15000],
        ]),
        ['2:1 t=2050-3250', '2:2 t=3250-10000', '2:3 t=11850-15000'],
      );
    });

    test('a verse said again right away is one piece', () {
      expect(
        pieces([
          [1, 0, 1000],
          [2, 1000, 4000],
          [2, 5000, 6000],
          [3, 6000, 7000],
        ]),
        ['2:1 t=0-1000', '2:2 t=1000-6000', '2:3 t=6000-7000'],
      );
    });

    test('one gone back to later is heard whole, not its last words', () {
      expect(
        pieces([
          [1, 0, 5000],
          [2, 5000, 8000],
          [1, 8000, 9000],
          [2, 9000, 13000],
        ]),
        ['2:1 t=0-5000', '2:2 t=9000-13000'],
      );
    });

    test('times that make no sense are an error, not a wrong verse', () {
      expect(
        () => pieces([
          [1, 5000, 4000],
        ]),
        throwsFormatException,
      );
      expect(() => pieces([]), throwsFormatException);
    });
  });
}
