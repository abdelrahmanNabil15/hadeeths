import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/features/quran/data/file_qcf_fonts.dart';
import 'package:mynewapp/features/quran/data/qcf_font_files.dart';

import '../../support/fake_dio.dart';

final _good = Uint8List.fromList(List.generate(64, (i) => i * 7 % 256));
final _other = Uint8List.fromList(List.generate(64, (i) => i * 3 % 256));

QcfFontFile _file(String name, Uint8List bytes) => QcfFontFile(
  url: 'https://fonts.test/$name.ttf',
  byteLength: bytes.length,
  fingerprint: fingerprint(bytes),
);

void main() {
  late Directory dir;
  late FakeAdapter server;
  late Uint8List served;
  late Map<String, Uint8List> registered;

  FileQcfFonts fonts({Uint8List? expected}) {
    final dio = Dio()..httpClientAdapter = server;
    return FileQcfFonts(
      directory: () async => dir,
      dio: dio,
      register: (family, bytes) async => registered[family] = bytes,
      pageFonts: [for (var p = 1; p <= 3; p++) _file('p$p', expected ?? _good)],
      suraNamesFont: _file('sura_names', expected ?? _good),
    );
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('qcf_fonts_test');
    served = _good;
    registered = {};
    server = FakeAdapter((o, _) async => ResponseBody.fromBytes(served, 200));
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('fetches a page font once, keeps it, and registers it', () async {
    final store = fonts();
    expect(store.loadedPageFamily(2), isNull);
    final family = await store.loadPage(2);
    expect(family, 'QCF2_P002');
    expect(store.loadedPageFamily(2), family);
    expect(registered[family], _good);
    expect(server.requests.single.uri.toString(), 'https://fonts.test/p2.ttf');
    expect(File('${dir.path}/p002.ttf').readAsBytesSync(), _good);
    // Already loaded: no second request.
    expect(await store.loadPage(2), family);
    expect(server.requests, hasLength(1));
  });

  test('a font kept on the device is used without the network', () async {
    File('${dir.path}/p001.ttf').writeAsBytesSync(_good);
    server = FakeAdapter(
      (o, _) async => throw dioError(o, DioExceptionType.connectionError),
    );
    expect(await fonts().loadPage(1), 'QCF2_P001');
    expect(server.requests, isEmpty);
  });

  test(
    'a kept font that is not the expected one is deleted and fetched again',
    () async {
      File('${dir.path}/p001.ttf').writeAsBytesSync(_other);
      expect(await fonts().loadPage(1), 'QCF2_P001');
      expect(server.requests, hasLength(1));
      expect(File('${dir.path}/p001.ttf').readAsBytesSync(), _good);
    },
  );

  test('refuses a downloaded font that is not the expected one', () async {
    served = _other;
    final store = fonts();
    await expectLater(store.loadPage(3), throwsA(isA<QcfFontUnavailable>()));
    expect(store.loadedPageFamily(3), isNull);
    expect(registered, isEmpty);
    expect(File('${dir.path}/p003.ttf').existsSync(), isFalse);
  });

  test(
    'offline with nothing kept: unavailable, and tried again next time',
    () async {
      server = FakeAdapter((o, n) async {
        if (n == 1) throw dioError(o, DioExceptionType.connectionError);
        return ResponseBody.fromBytes(_good, 200);
      });
      final store = fonts();
      await expectLater(store.loadPage(1), throwsA(isA<QcfFontUnavailable>()));
      expect(await store.loadPage(1), 'QCF2_P001');
    },
  );

  test('requests for the same font at once share one download', () async {
    final store = fonts();
    final both = await Future.wait([store.loadPage(2), store.loadPage(2)]);
    expect(both, ['QCF2_P002', 'QCF2_P002']);
    expect(server.requests, hasLength(1));
  });

  test('loads the sura-name font under its own family', () async {
    final store = fonts();
    expect(store.loadedSuraNamesFamily, isNull);
    expect(await store.loadSuraNames(), 'QCF2_SURA_NAMES');
    expect(store.loadedSuraNamesFamily, 'QCF2_SURA_NAMES');
  });

  test('a page outside the mushaf is refused', () {
    expect(() => fonts().loadPage(0), throwsRangeError);
    expect(() => fonts().loadPage(4), throwsRangeError);
  });
}
