import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/integrity/fingerprint.dart';
import 'package:mynewapp/core/network/quran_content_client.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';

class _Kept {
  const _Kept(this.path, this.source, this.bytes);

  final String path;

  /// The fingerprint of the address it came from.
  final String source;
  final int bytes;
}

/// [RecitationLibrary] in a folder: `<reciter>/<sura><verse>-<source>.mp3`. The name says it all,
/// so there is no index that could disagree with the files. A file is written under another name
/// and renamed once it is whole, so one cut short is never played.
class FileRecitationLibrary implements RecitationLibrary {
  FileRecitationLibrary({required this.directory, required this.dio});

  /// The folder to keep them in, out of the device's backups.
  final Future<Directory> Function() directory;
  final Dio dio;

  static final _name = RegExp(r'^(\d{3})(\d{3})-([0-9a-f]{16})\.mp3$');

  final _files = <int, Map<VerseRef, _Kept>>{};
  final _pending = <(int, VerseRef), Future<Uri>>{};
  final _summary = <int, KeptRecitation>{};
  Future<Directory>? _opening;

  static String _source(Uri source) => fingerprint(utf8.encode('$source'));

  static String _join(String folder, String name) =>
      '$folder${Platform.pathSeparator}$name';

  @override
  Future<void> open() => _open();

  Future<Directory> _open() => _opening ??= _read().onError<Object>((e, s) {
    _opening = null;
    Error.throwWithStackTrace(e, s);
  });

  Future<Directory> _read() async {
    final root = await directory();
    if (!root.existsSync()) return root;
    await for (final folder in root.list()) {
      final id = int.tryParse(folder.uri.pathSegments.lastWhere(_named));
      if (folder is! Directory || id == null) continue;
      final verses = <VerseRef, _Kept>{};
      await for (final file in folder.list()) {
        if (file is! File) continue;
        final match = _name.firstMatch(file.uri.pathSegments.last);
        if (match == null) {
          // A download that was cut short.
          await _delete(file.path);
          continue;
        }
        final verse = VerseRef(int.parse(match[1]!), int.parse(match[2]!));
        verses[verse] = _Kept(file.path, match[3]!, await file.length());
      }
      if (verses.isEmpty) continue;
      _files[id] = verses;
      _summarize(id);
    }
    return root;
  }

  static bool _named(String segment) => segment.isNotEmpty;

  void _summarize(int reciterId) {
    final files = _files[reciterId];
    if (files == null || files.isEmpty) {
      _files.remove(reciterId);
      _summary.remove(reciterId);
      return;
    }
    final verses = <int, int>{};
    var bytes = 0;
    for (final MapEntry(key: verse, value: file) in files.entries) {
      verses.update(verse.sura, (n) => n + 1, ifAbsent: () => 1);
      bytes += file.bytes;
    }
    _summary[reciterId] = KeptRecitation(verses: verses, bytes: bytes);
  }

  @override
  Map<int, KeptRecitation> get kept => Map.unmodifiable(_summary);

  @override
  Uri? find(int reciterId, VerseRef verse) {
    final file = _files[reciterId]?[verse];
    return file == null ? null : Uri.file(file.path);
  }

  @override
  bool isFrom(int reciterId, VerseRef verse, Uri source) =>
      _files[reciterId]?[verse]?.source == _source(source);

  @override
  Future<Uri> keep(int reciterId, VerseRef verse, Uri source) async {
    if (isFrom(reciterId, verse, source)) return find(reciterId, verse)!;
    final key = (reciterId, verse);
    return _pending[key] ??= _fetch(reciterId, verse, source).whenComplete(() {
      _pending.remove(key);
    });
  }

  Future<Uri> _fetch(int reciterId, VerseRef verse, Uri source) async {
    final List<int> bytes;
    try {
      final response = await dio.getUri<List<int>>(
        source,
        options: Options(responseType: ResponseType.bytes),
      );
      bytes = response.data ?? const [];
      final expected = int.tryParse(
        response.headers.value(Headers.contentLengthHeader) ?? '',
      );
      if (bytes.isEmpty || expected != null && expected != bytes.length) {
        throw const Failure(FailureKind.noConnection);
      }
    } on DioException catch (e) {
      throw QuranContentClient.mapDioException(e);
    }
    try {
      final root = await _open();
      final folder = Directory(_join(root.path, '$reciterId'));
      await folder.create(recursive: true);
      String three(int n) => n.toString().padLeft(3, '0');
      final name =
          '${three(verse.sura)}${three(verse.verse)}-${_source(source)}.mp3';
      final path = _join(folder.path, name);
      final part = File('$path.part');
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(path);
      final before = _files[reciterId]?[verse];
      if (before != null && before.path != path) await _delete(before.path);
      (_files[reciterId] ??= {})[verse] = _Kept(
        path,
        _source(source),
        bytes.length,
      );
      _summarize(reciterId);
      return Uri.file(path);
    } on FileSystemException {
      throw const RecitationStorageException();
    }
  }

  static Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }

  @override
  Future<void> removeVerse(int reciterId, VerseRef verse) async {
    await _open();
    final file = _files[reciterId]?.remove(verse);
    if (file == null) return;
    await _delete(file.path);
    _summarize(reciterId);
  }

  @override
  Future<void> remove(int reciterId, {int? sura}) async {
    await _open();
    final gone = [
      for (final verse in _files[reciterId]?.keys ?? const <VerseRef>[])
        if (sura == null || verse.sura == sura) verse,
    ];
    for (final verse in gone) {
      await _delete(_files[reciterId]!.remove(verse)!.path);
    }
    _summarize(reciterId);
  }

  @override
  Future<void> clear() async {
    await _open();
    for (final reciterId in _files.keys.toList()) {
      await remove(reciterId);
    }
  }
}
