// Draws the video studio for visual review (not part of the normal test run).
//
//   flutter test test_screens/verse_video_page_test.dart
//
// Images land in `build/screens/video_page/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/pages/verse_video_page.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../test/support/test_app.dart';
import '../test/support/video_fakes.dart';
import 'verse_video_films_test.dart' show loadFilmFonts;

void main() {
  setUpAll(loadFilmFonts);

  for (final (name, look, locale, tap) in [
    ('nature', const VideoLook(style: VideoStyle.valley), 'ar', null),
    ('motion', const VideoLook(style: VideoStyle.lanterns), 'ar', null),
    ('script', const VideoLook(style: VideoStyle.oneWord), 'ar', null),
    ('look', const VideoLook(style: VideoStyle.sunset), 'ar', 'الشكل'),
    ('making', const VideoLook(style: VideoStyle.silk), 'ar', 'اعمل الفيديو'),
    ('all', const VideoLook(style: VideoStyle.lavender), 'ar', 'كل الأشكال'),
    ('occasions', const VideoLook(style: VideoStyle.valley), 'ar', 'مناسبات'),
    ('mosques', const VideoLook(style: VideoStyle.whiteMosque), 'ar', null),
    ('en', const VideoLook(style: VideoStyle.milkyWay), 'en', null),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
      addTearDown(tester.view.reset);
      final folder = Directory.systemTemp.createTempSync('studio');
      addTearDown(() => folder.deleteSync(recursive: true));
      final settings = SettingsCubit(
        InMemorySettingsRepository(),
        const AppSettings(
          quranReciterId: 7,
          quranReciterName: 'Mishari Rashid al-`Afasy',
        ),
      );
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: BlocProvider<SettingsCubit>.value(
            value: settings,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(locale),
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: VerseVideoPage(
                text: QuranText.parseTanzil(
                  File('assets/quran/quran-uthmani.txt').readAsStringSync(),
                ),
                lines: MushafLines.parse(
                  File(
                    'assets/quran/mushaf-madinah-lines.txt',
                  ).readAsStringSync(),
                ),
                verse: const VerseRef(93, 5),
                services: fakeVideoServices(
                  folder,
                  store: InMemoryVideoLookStore(look),
                  voices: FakeVerseVoiceSource(),
                  day: const OccasionDay(daysToRamadan: 38),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> wait(int times) => tester
          .runAsync(() async {
            for (var i = 0; i < times; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 60));
              await tester.pump(const Duration(milliseconds: 100));
            }
          })
          .then((_) {});
      await wait(25);
      if (tap != null) {
        final target = tap == 'الشكل'
            ? find.bySemanticsLabel(RegExp('^$tap: '))
            : name == 'all'
            ? find.byTooltip(tap)
            : find.text(tap);
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await wait(12);
      }
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/screens/video_page/$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
      await wait(3);
    });
  }
}
