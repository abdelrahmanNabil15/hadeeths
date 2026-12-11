import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';

/// Reads the bundled mushaf lines file, checks that it is exactly the expected one (the same way
/// as the Quran text), and parses it on a background isolate. The result is kept for the life of
/// the app.
///
/// With a [glyphFile], the lines' QCF V2 glyphs are read the same way and attached to them. That
/// file is optional: if it is missing, damaged or does not match the lines, the lines are still
/// given, without glyphs, and the pages are set in the bundled Unicode font.
class BundledMushafLinesSource implements MushafLinesSource {
  BundledMushafLinesSource({
    required this.file,
    required this.loadAsset,
    this.glyphFile,
  });

  final QuranFile file;
  final QuranFile? glyphFile;

  /// Reads an asset's bytes (the app passes the asset bundle; tests pass a map).
  final Future<ByteData> Function(String path) loadAsset;

  Future<MushafLines>? _loaded;

  @override
  Future<MushafLines> load() => _loaded ??= _load().catchError((Object e) {
    _loaded = null;
    throw e;
  });

  Future<Uint8List> _verified(QuranFile file) async {
    final ByteData data;
    try {
      data = await loadAsset(file.assetPath);
    } on Object {
      throw QuranUnavailable('missing file ${file.assetPath}');
    }
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    if (bytes.length != file.byteLength ||
        fingerprint(bytes) != file.fingerprint) {
      throw QuranUnavailable('${file.assetPath} is not the verified one');
    }
    return Uint8List.fromList(bytes);
  }

  Future<MushafLines> _load() async {
    final bytes = await _verified(file);
    Uint8List? glyphBytes;
    final glyphFile = this.glyphFile;
    if (glyphFile != null) {
      try {
        glyphBytes = await _verified(glyphFile);
      } on QuranUnavailable {
        // The lines are still set, in the Unicode font.
      }
    }
    try {
      return await Isolate.run(() {
        final lines = MushafLines.parse(utf8.decode(bytes));
        if (glyphBytes == null) return lines;
        try {
          return lines.withGlyphs(
            MushafGlyphs.parse(utf8.decode(glyphBytes), lines),
          );
        } on FormatException {
          return lines;
        }
      });
    } on FormatException catch (e) {
      throw QuranUnavailable(
        'the bundled lines file does not read: ${e.message}',
      );
    }
  }
}
