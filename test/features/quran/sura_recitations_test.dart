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
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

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
    expect(AudioPiece.of(file), isNull);
  });

  test('the suras left out are left out of the count', () {
    expect(RecitationSizes.versesOf(7), RecitationSizes.allVerses);
    expect(RecitationSizes.versesOf(97), RecitationSizes.allVerses - 45 - 21);
    expect(SuraRecitations.has(7), isFalse);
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
      final kept = File.fromUri(await library.keep(97, verse, source));
      final bytes = kept.readAsBytesSync();
      expect(bytes.length, inInclusiveRange(384 * 9, 384 * 10));
      // One frame on, for the one about the file.
      expect(bytes[100], 11);
      expect(library.isFrom(97, verse, source), isTrue);
      expect(library.isFrom(97, verse, file), isFalse);
      await library.keep(
        97,
        const VerseRef(2, 4),
        AudioPiece(file, 480, 900).address,
      );
      expect(server.ranges, hasLength(3));
    });

    test('borrowed, it is not kept, and does not pile up', () async {
      final files = [
        for (var i = 1; i <= 6; i++)
          File.fromUri(await library.borrow(97, VerseRef(2, i), source)),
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
        await library.borrow(97, verse, source),
      ).readAsBytesSync();
      expect(bytes[100], 10);
    });

    test('a server that would send everything is refused', () async {
      server.ignoresRanges = true;
      await expectLater(
        library.borrow(97, verse, source),
        throwsA(isA<Failure>()),
      );
    });
  });

  group("the source's answer", () {
    Map<String, dynamic> answer(List<(int, int)> times) => {
      'audio_file': {
        'audio_url': '$file',
        'timestamps': [
          for (final (i, (from, to)) in times.indexed)
            {
              'verse_key': '2:${i + 1}',
              'timestamp_from': from,
              'timestamp_to': to,
            },
        ],
      },
    };

    test('a verse goes on until the next, but not through a long silence', () {
      final verses = suraRecitationFromJson(
        answer([(280, 3080), (3300, 9010), (12000, 15000)]),
      );
      expect(verses.values.map((v) => v.fragment), [
        't=280-3300',
        't=3300-10010',
        't=12000-15000',
      ]);
    });

    test('late times are moved, but never before the start', () {
      final verses = suraRecitationFromJson(
        answer([(0, 5620), (5620, 9000)]),
        shift: -250,
      );
      expect(verses.values.map((v) => v.fragment), ['t=0-5370', 't=5370-9000']);
    });

    test('times that make no sense are an error, not a wrong verse', () {
      expect(
        () => suraRecitationFromJson(answer([(5000, 9000), (0, 4000)])),
        throwsFormatException,
      );
      expect(() => suraRecitationFromJson(answer([])), throwsFormatException);
    });

    test('only reciters whose times were checked are listed', () {
      final reciters = suraRecitersFromJson({
        'reciters': [
          {
            'id': 97,
            'name': 'Yasser ad-Dussary',
            'style': {'name': 'Murattal'},
          },
          {'id': 168, 'name': 'Someone', 'style': null},
        ],
      });
      expect(reciters.single.id, 97);
      expect(reciters.single.style, 'Murattal');
    });
  });
}
