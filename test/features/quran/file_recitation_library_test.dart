import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/features/quran/data/file_recitation_library.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

class _Server implements HttpClientAdapter {
  int calls = 0;
  int status = 200;

  /// What the server says the length is, when it is not what it sends.
  int? claimed;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    calls++;
    return ResponseBody.fromBytes(
      [1, 2, 3, 4],
      status,
      headers: {
        Headers.contentLengthHeader: ['${claimed ?? 4}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory root;
  late _Server server;
  const verse = VerseRef(2, 255);
  final source = Uri.parse('https://example.test/a/002255.mp3');

  FileRecitationLibrary library() => FileRecitationLibrary(
    directory: () async => root,
    temporary: () async => Directory('${root.path}-borrowed'),
    dio: Dio()..httpClientAdapter = server,
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('recitations');
    server = _Server();
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('a verse is downloaded once, and found again after a restart', () async {
    final first = library();
    await first.open();
    expect(first.find(7, verse), isNull);
    final file = await first.keep(7, verse, source);
    expect(File.fromUri(file).readAsBytesSync(), [1, 2, 3, 4]);
    await first.keep(7, verse, source);
    expect(server.calls, 1);

    final second = library();
    await second.open();
    expect(second.find(7, verse), file);
    expect(second.isFrom(7, verse, source), isTrue);
    expect(second.kept[7]!.bytes, 4);
    expect(second.kept[7]!.verses, {2: 1});
  });

  test('a replaced recording takes the place of the old one', () async {
    final kept = library();
    final old = await kept.keep(7, verse, source);
    final fresh = await kept.keep(7, verse, source.resolve('new.mp3'));
    expect(File.fromUri(old).existsSync(), isFalse);
    expect(kept.find(7, verse), fresh);
    expect(kept.kept[7]!.total, 1);
  });

  test('one cut short is not kept, and leaves nothing behind', () async {
    server.claimed = 9;
    final kept = library();
    await expectLater(kept.keep(7, verse, source), throwsA(isA<Failure>()));
    expect(kept.find(7, verse), isNull);

    final folder = Directory('${root.path}/7')..createSync();
    final part = File('${folder.path}/002255-0000000000000000.mp3.part')
      ..writeAsBytesSync([1]);
    await library().open();
    expect(part.existsSync(), isFalse);
  });

  test('one the source does not have is said so', () async {
    server.status = 404;
    await expectLater(
      library().keep(7, verse, source),
      throwsA(
        isA<Failure>().having((f) => f.kind, 'kind', FailureKind.notFound),
      ),
    );
  });

  test('a sura, a reciter or everything can be removed', () async {
    final kept = library();
    await kept.keep(7, verse, source);
    await kept.keep(7, const VerseRef(1, 1), source);
    await kept.keep(8, verse, source);
    await kept.remove(7, sura: 2);
    expect(kept.kept[7]!.verses, {1: 1});
    await kept.remove(7);
    expect(kept.kept.keys, [8]);
    await kept.clear();
    expect(kept.kept, isEmpty);
    expect(root.listSync(recursive: true).whereType<File>(), isEmpty);
  });
}
