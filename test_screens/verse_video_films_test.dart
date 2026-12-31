// Draws every style of verse film for visual review (not part of the normal test run).
//
//   flutter test test_screens/verse_video_films_test.dart
//
// Images land in `build/screens/video/`. With `--dart-define=FILM=stars` that film's frames are written
// instead, raw, for `ffmpeg -f rawvideo -pix_fmt rgba -s 1080x1920 -r 24`; see docs/VERSE_VIDEO.md.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_assets.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_film.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';
import 'package:mynewapp/features/verse_video/presentation/video_labels.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

Future<void> loadFilmFonts() async {
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  }
  for (final (family, file) in const [
    ('KFGQPCHafs', 'UthmanicHafs1Ver18'),
    ('AmiriQuran', 'AmiriQuran'),
    ('Amiri', 'Amiri-Bold'),
    ('Cairo', 'Cairo'),
  ]) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

List<String> _words(MushafLines lines, int sura, int verse) => [
  for (
    var page = lines.pageOf(VerseRef(sura, verse))!;
    page <= lines.pages && page <= lines.pageOf(VerseRef(sura, verse))! + 1;
    page++
  )
    for (final line in lines.page(page).whereType<VerseLine>())
      for (final piece in line.pieces)
        if (piece.sura == sura && piece.verse == verse) ...piece.words,
];

void main() {
  const only = String.fromEnvironment('FILM');
  const verses = String.fromEnvironment('VERSES', defaultValue: '93:3-5');
  const mood = String.fromEnvironment('MOOD', defaultValue: 'cinema');
  const frame = String.fromEnvironment('FRAME', defaultValue: 'full');
  const voice = String.fromEnvironment('VOICE');
  const out = String.fromEnvironment(
    'OUT',
    defaultValue: 'build/screens/video',
  );
  final [sura, range] = verses.split(':');
  final ends = range.split('-').map(int.parse).toList();
  const days = int.fromEnvironment('DAYS', defaultValue: 38);

  testWidgets('films', (tester) async {
    await tester.runAsync(() async {
      await loadFilmFonts();
      Directory(out).createSync(recursive: true);
      final lines = MushafLines.parse(
        File('assets/quran/mushaf-madinah-lines.txt').readAsStringSync(),
      );
      // {"lengths": [...], "times": [[[from, to], ...], ...], "loudness": [...]}, in seconds.
      final heard = voice.isEmpty
          ? null
          : jsonDecode(File(voice).readAsStringSync()) as Map<String, dynamic>;
      double number(Object? n) => (n! as num).toDouble();
      final timeline = VerseTimeline.of([
        for (var n = ends.first; n <= ends.last; n++)
          VerseSpeech(
            number: n,
            words: _words(lines, int.parse(sura), n),
            length: heard == null
                ? null
                : number((heard['lengths'] as List)[n - ends.first]),
            times: heard == null
                ? null
                : [
                    for (final word
                        in (heard['times'] as List)[n - ends.first] as List)
                      (number((word as List)[0]), number(word[1])),
                  ],
          ),
      ], capacity: frame == 'band' ? 30 : 46);
      final assets = VideoAssets(rootBundle);
      final l10n = await AppLocalizations.delegate.load(
        const ui.Locale(String.fromEnvironment('LOCALE', defaultValue: 'ar')),
      );
      for (final style in VideoStyle.values) {
        if (only.isNotEmpty && style.name != only) continue;
        await assets.loadFull(style);
        // An occasion is seen with a verse of its own, unless a recitation is given.
        final passage = heard == null ? occasionPassages[style]?.first : null;
        final film = VideoFilm(
          look: VideoLook(
            style: style,
            mood: VideoMood.values.byName(mood),
            frame: VideoFrame.values.byName(frame),
          ),
          timeline: passage == null
              ? timeline
              : VerseTimeline.of([
                  for (var n = passage.first; n <= passage.last; n++)
                    VerseSpeech(
                      number: n,
                      words: _words(lines, passage.sura, n),
                    ),
                ]),
          title: l10n.occasionTitle(
            style,
            const OccasionDay(daysToRamadan: days),
            arabicIndicDigits,
          ),
          labels: (
            reference: const String.fromEnvironment(
              'LABEL',
              defaultValue: 'سورة الضحى · الآيات ٣–٥',
            ),
            app: 'سكينة',
            direction: TextDirection.rtl,
          ),
          script: const WordScript(VideoFont.mushaf, QuranRiwaya.hafs),
          assets: assets,
          loudness: heard == null
              ? null
              : [for (final v in heard['loudness'] as List) number(v)],
        );
        if (only.isNotEmpty) {
          const part = int.fromEnvironment('PART');
          const parts = int.fromEnvironment('PARTS', defaultValue: 1);
          final count = (film.duration * 24).ceil();
          final file = File(
            '$out/$only.$part.rgba',
          ).openSync(mode: FileMode.write);
          for (
            var i = count * part ~/ parts;
            i < count * (part + 1) ~/ parts;
            i++
          ) {
            file.writeFromSync(await film.frame(i / 24, 1080, 1920));
          }
          file.closeSync();
        } else {
          for (final (i, t) in [film.poster, film.duration * 0.62].indexed) {
            final bytes = await film.frame(t, 540, 960);
            final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
            final codec = await ui.ImageDescriptor.raw(
              buffer,
              width: 540,
              height: 960,
              pixelFormat: ui.PixelFormat.rgba8888,
            ).instantiateCodec();
            final image = (await codec.getNextFrame()).image;
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File(
              '$out/${style.index.toString().padLeft(2, '0')}_${style.name}_$i.png',
            ).writeAsBytesSync(png!.buffer.asUint8List());
          }
        }
        film.dispose();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
