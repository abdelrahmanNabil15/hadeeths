import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// Reads the bundled readings, each only when it is first chosen, and refuses any file that is not
/// exactly the recorded one.
class BundledRiwayaSource implements RiwayaSource {
  BundledRiwayaSource({
    required this.files,
    required this.loadAsset,
    this.differences = const {},
  });

  final Map<QuranRiwaya, QuranFile> files;

  /// The words of each that are not as in Hafs; those of one not here are not marked.
  final Map<QuranRiwaya, QuranFile> differences;
  final Future<ByteData> Function(String path) loadAsset;

  final _loaded = <QuranRiwaya, Future<RiwayaText>>{};

  @override
  Future<RiwayaText> load(QuranRiwaya riwaya) =>
      _loaded[riwaya] ??= _load(riwaya).catchError((Object e) {
        _loaded.remove(riwaya); // a later attempt may succeed
        throw e;
      });

  Future<RiwayaText> _load(QuranRiwaya riwaya) async {
    final file = files[riwaya];
    if (file == null) throw QuranUnavailable('no file for ${riwaya.name}');
    final changed = differences[riwaya];
    final [bytes, ...rest] = await Future.wait([
      _read(file),
      if (changed != null) _read(changed),
    ]);
    try {
      return await Isolate.run(
        () => _parse(riwaya, bytes, rest.firstOrNull ?? Uint8List(0)),
      );
    } on FormatException catch (e) {
      throw QuranUnavailable('the bundled file does not read: ${e.message}');
    }
  }

  Future<Uint8List> _read(QuranFile file) async {
    final ByteData data;
    try {
      data = await loadAsset(file.assetPath);
    } on Object {
      throw QuranUnavailable('missing file ${file.assetPath}');
    }
    final bytes = Uint8List.fromList(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    if (bytes.length != file.byteLength ||
        fingerprint(bytes) != file.fingerprint) {
      throw const QuranUnavailable('the bundled file is not the verified one');
    }
    return bytes;
  }

  static RiwayaText _parse(
    QuranRiwaya riwaya,
    Uint8List bytes,
    Uint8List differences,
  ) => RiwayaText.parse(
    riwaya,
    utf8.decode(bytes),
    differences: utf8.decode(differences),
  );
}
