import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/features/quran/data/qcf_font_files.dart';
import 'package:mynewapp/features/quran/data/qcf_font_manifest.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';

/// Thrown when a QCF font cannot be had: not on the device, not downloadable, or not the exact
/// file recorded in `qcf_font_manifest.dart`.
class QcfFontUnavailable implements Exception {
  const QcfFontUnavailable(this.message);

  final String message;

  @override
  String toString() => 'QcfFontUnavailable: $message';
}

/// The QCF V2 fonts, each fetched from Quran.com's CDN the first time a page needs it, kept in the
/// app's own folder, and checked against its recorded size and fingerprint every time it is read,
/// so a damaged, truncated or changed file is never drawn (it is deleted, and fetched again later).
///
/// Nothing about the user is sent: each request is a plain `GET` of the font's address. A page
/// already on the device needs no connection.
class FileQcfFonts implements MushafPageFonts {
  FileQcfFonts({
    required this.directory,
    required this.dio,
    required this.register,
    this.pageFonts = qcfPageFonts,
    this.suraNamesFont = qcfSuraNamesFont,
  });

  /// The folder the fonts are kept in (created when first needed).
  final Future<Directory> Function() directory;
  final Dio dio;

  /// Makes [bytes] drawable under the family name [family] (the app passes Flutter's font
  /// loader; tests record the call).
  final Future<void> Function(String family, Uint8List bytes) register;

  final List<QcfFontFile> pageFonts;
  final QcfFontFile suraNamesFont;

  final _loaded = <String, String>{};
  final _pending = <String, Future<String>>{};

  static String _pageKey(int page) => 'p${page.toString().padLeft(3, '0')}';
  static const _suraNamesKey = 'sura_names';

  @override
  String? loadedPageFamily(int page) => _loaded[_pageKey(page)];

  @override
  Future<String> loadPage(int page) {
    RangeError.checkValueInInterval(page, 1, pageFonts.length, 'page');
    final key = _pageKey(page);
    return _load(key, 'QCF2_${key.toUpperCase()}', pageFonts[page - 1]);
  }

  @override
  String? get loadedSuraNamesFamily => _loaded[_suraNamesKey];

  @override
  Future<String> loadSuraNames() =>
      _load(_suraNamesKey, 'QCF2_SURA_NAMES', suraNamesFont);

  Future<String> _load(String key, String family, QcfFontFile file) {
    final done = _loaded[key];
    if (done != null) return Future.value(done);
    // The callback must not return the removed future: whenComplete would wait on it, and so
    // on itself.
    return _pending[key] ??= _fetch(key, family, file).whenComplete(() {
      _pending.remove(key);
    });
  }

  bool _expected(List<int> bytes, QcfFontFile file) =>
      bytes.length == file.byteLength && fingerprint(bytes) == file.fingerprint;

  Future<String> _fetch(String key, String family, QcfFontFile file) async {
    final dir = await directory();
    final local = File('${dir.path}${Platform.pathSeparator}$key.ttf');
    Uint8List? bytes;
    try {
      if (local.existsSync()) {
        final kept = await local.readAsBytes();
        if (_expected(kept, file)) {
          bytes = kept;
        } else {
          await local.delete();
        }
      }
    } on FileSystemException {
      // Unreadable: fetched again below.
    }
    if (bytes == null) {
      final Response<List<int>> response;
      try {
        response = await dio.get<List<int>>(
          file.url,
          options: Options(responseType: ResponseType.bytes),
        );
      } on DioException catch (e) {
        throw QcfFontUnavailable('$key could not be fetched: ${e.type}');
      }
      final fetched = response.data;
      if (fetched == null || !_expected(fetched, file)) {
        throw QcfFontUnavailable('$key is not the expected font');
      }
      bytes = Uint8List.fromList(fetched);
      try {
        if (!dir.existsSync()) dir.createSync(recursive: true);
        // Written whole, then moved into place, so a half-written file is never read back.
        final part = File('${local.path}.part');
        await part.writeAsBytes(bytes, flush: true);
        await part.rename(local.path);
      } on FileSystemException {
        // Not kept (a full disk, say): still drawn now, fetched again next time.
      }
    }
    await register(family, bytes);
    _loaded[key] = family;
    return family;
  }
}
