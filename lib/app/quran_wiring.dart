import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/core/platform/device_channel.dart';
import 'package:mynewapp/features/quran/data/bundled_mushaf_lines_source.dart';
import 'package:mynewapp/features/quran/data/bundled_quran_source.dart';
import 'package:mynewapp/features/quran/data/bundled_riwaya_source.dart';
import 'package:mynewapp/features/quran/data/file_qcf_fonts.dart';
import 'package:mynewapp/features/quran/data/file_recitation_library.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// The verified Quran file shipped with the app. The app reads only this exact file.
///
/// To replace it (for a Tanzil update): download the Tanzil text exactly as described in `docs/QURAN_SOURCE_OPTIONS.md`,
/// save it unchanged as `assets/quran/quran-uthmani.txt`, list it under `assets` in
/// `pubspec.yaml`, then record its size and fingerprint here (`dart run tool/quran_fingerprint.dart
/// assets/quran/quran-uthmani.txt`; a test reads the file and fails if they do not match).
///
/// Recorded 2026-10-09 from the owner's download: Tanzil Quran Text (Uthmani, Version 1.1),
/// with pause marks, sajdah and rub-el-hizb signs, text with aya numbers; 114 suras, 6236 verses.
const bundledQuranFile = QuranFile(
  assetPath: 'assets/quran/quran-uthmani.txt',
  byteLength: 1396684,
  fingerprint: '4530c298616797b3',
);

QuranSource buildQuranSource() =>
    BundledQuranSource(file: bundledQuranFile, loadAsset: rootBundle.load);

/// The other readings, each with the font its text is made for (see the files' own notices).
const bundledRiwayaFiles = {
  QuranRiwaya.warsh: QuranFile(
    assetPath: 'assets/quran/quran-warsh.txt',
    byteLength: 1445391,
    fingerprint: '84155f0bbb0e348d',
  ),
  QuranRiwaya.qalun: QuranFile(
    assetPath: 'assets/quran/quran-qalun.txt',
    byteLength: 1440513,
    fingerprint: '0dadf12d024e3e24',
  ),
};

/// The words of each that are not as in Hafs. Built by
/// `python -I tool/build_riwaya_differences.py` from the texts above; no scholar has reviewed them yet, which the readings wait for.
const bundledRiwayaDifferences = {
  QuranRiwaya.warsh: QuranFile(
    assetPath: 'assets/quran/differences-warsh.txt',
    byteLength: 54678,
    fingerprint: '7b9dd84ba4eb4c59',
  ),
  QuranRiwaya.qalun: QuranFile(
    assetPath: 'assets/quran/differences-qalun.txt',
    byteLength: 11958,
    fingerprint: '6796dd938ad46560',
  ),
};

RiwayaSource buildRiwayaSource() => BundledRiwayaSource(
  files: bundledRiwayaFiles,
  differences: bundledRiwayaDifferences,
  loadAsset: rootBundle.load,
);

/// The 15-line Madinah mushaf's lines, in the King Fahd Complex's Uthmani Hafs text. Built by
/// `dart run tool/build_mushaf_lines.dart <cache-dir>` (from the Quran.com API, 2026-11-21); to
/// rebuild, run it again and record the new size and fingerprint here (`dart run
/// tool/quran_fingerprint.dart assets/quran/mushaf-madinah-lines.txt`; a test checks them).
const bundledMushafLinesFile = QuranFile(
  assetPath: 'assets/quran/mushaf-madinah-lines.txt',
  byteLength: 1524618,
  fingerprint: 'f97203e59d5ed180',
);

/// The same lines as QCF V2 page-font glyphs. Built by
/// `dart run tool/build_mushaf_glyphs.dart <cache-dir>` (from the Quran.com API), which also
/// regenerates `qcf_font_manifest.dart` (from the Quran.com API and CDN, 2026-12-09); record
/// the new size and fingerprint here (`dart run tool/quran_fingerprint.dart
/// assets/quran/mushaf-qcf-v2-glyphs.txt`; a test checks them).
const bundledMushafGlyphsFile = QuranFile(
  assetPath: 'assets/quran/mushaf-qcf-v2-glyphs.txt',
  byteLength: 518958,
  fingerprint: 'd1f2f4c1e8e60096',
);

MushafLinesSource buildMushafLinesSource() => BundledMushafLinesSource(
  file: bundledMushafLinesFile,
  glyphFile: bundledMushafGlyphsFile,
  loadAsset: rootBundle.load,
);

/// The QCF V2 fonts, fetched from Quran.com's CDN the first time a page needs them and kept in
/// [support] (the app's private storage), so a page read once reads offline after.
MushafPageFonts buildQcfFonts(Directory support) => FileQcfFonts(
  directory: () async =>
      Directory('${support.path}${Platform.pathSeparator}qcf_v2'),
  dio: Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
    ),
  ),
  register: (family, bytes) => (FontLoader(
    family,
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load(),
);

/// The recitations kept on the device, out of its backups: a mushaf is gigabytes, and can be
/// downloaded again. [support] is used where the device has no such folder.
RecitationLibrary buildRecitationLibrary(
  Directory support,
  DeviceStorage device,
) => FileRecitationLibrary(
  directory: () async => Directory(
    '${await device.unbackedFolder() ?? support.path}'
    '${Platform.pathSeparator}recitations',
  ),
  temporary: () async => Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}recitations',
  ),
  dio: Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
    ),
  ),
);
