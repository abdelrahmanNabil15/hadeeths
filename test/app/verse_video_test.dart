import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_picker.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/pages/verse_video_page.dart';
import 'package:mynewapp/features/verse_video/presentation/widgets/film_stage.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../support/fake_backend.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';
import '../support/video_fakes.dart';

class _Studio {
  final folder = Directory.systemTemp.createTempSync('verse_video_page');
  final encoder = FakeVideoEncoder();
  final sharer = FakeVideoSharer();
  final voices = FakeVerseVoiceSource();
  final store = InMemoryVideoLookStore(
    const VideoLook(style: VideoStyle.goldDust),
  );
  final player = FakeQuranAudioPlayer();
}

Future<_Studio> _open(
  WidgetTester tester, {
  String locale = 'en',
  double textScale = 1,
  Size size = const Size(390, 844),
  OccasionDay? day,
  QuranRiwaya riwaya = QuranRiwaya.hafs,
  bool wholeText = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final studio = _Studio();
  addTearDown(() => studio.folder.deleteSync(recursive: true));
  // The occasions have verses from all over it.
  final text = wholeText
      ? QuranText.parseTanzil(
          File('assets/quran/quran-uthmani.txt').readAsStringSync(),
        )
      : await FakeQuranSource().load();
  final settings = SettingsCubit(
    InMemorySettingsRepository(),
    const AppSettings(quranReciterId: 7, quranReciterName: 'A Reciter'),
  );
  addTearDown(settings.close);
  await tester.pumpWidget(
    BlocProvider<SettingsCubit>.value(
      value: settings,
      child: MaterialApp(
        locale: Locale(locale),
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: VerseVideoPage(
          text: text,
          verse: const VerseRef(2, 3),
          services: fakeVideoServices(
            studio.folder,
            encoder: studio.encoder,
            sharer: studio.sharer,
            store: studio.store,
            voices: studio.voices,
            player: () => studio.player,
            day: day,
          ),
          riwaya: riwaya,
        ),
      ),
    ),
  );
  await _settle(tester);
  return studio;
}

/// The film never stands still, so nothing settles by itself.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

VideoLook _look(WidgetTester tester) =>
    tester.widget<FilmStage>(find.byType(FilmStage)).film.look;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  testWidgets('a long press on a verse opens it only when it is on', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final on in [false, true]) {
      await pumpApp(
        tester,
        FakeBackend(),
        locale: 'en',
        features: FeatureFlags(quran: true, verseVideos: on),
        quran: FakeQuranSource(),
        quranUserData: InMemoryQuranUserData(),
        videoLookStore: InMemoryVideoLookStore(),
        videoEncoder: FakeVideoEncoder(),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Quran'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2. Al-Baqarah'));
      await tester.pumpAndSettle();
      await longPressVerse(tester, placeholderVerse(2, 3));
      final entry = find.text('Verse video');
      expect(entry, on ? findsOneWidget : findsNothing);
      if (!on) continue;
      await tester.tap(entry);
      await _settle(tester);
      expect(find.byType(VerseVideoPage), findsOneWidget);
    }
  });

  testWidgets('only the film in the middle moves', (tester) async {
    await _open(tester);
    expect(find.byType(FilmStage), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await _settle(tester);
    expect(find.byType(FilmStage), findsOneWidget);
    expect(_look(tester).style, isNot(VideoStyle.goldDust));
  });

  testWidgets('it stands still for who asked for less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester);
    await tester.pumpAndSettle();
    expect(find.byType(FilmStage), findsOneWidget);
  });

  testWidgets('shelves, moods and the finer choices', (tester) async {
    final studio = await _open(tester);
    expect(find.text('Cinema'), findsNothing);
    await _tap(tester, find.text('Nature'));
    expect(_look(tester).style, VideoStyle.field);
    await _tap(tester, find.text('Moonlight'));
    expect(_look(tester).mood, VideoMood.moonlight);
    await _tap(tester, find.bySemanticsLabel(RegExp('^Look: ')));
    await tester.tap(find.text('Gold'));
    await _settle(tester);
    expect(_look(tester).ink, VideoInk.gold);
    await tester.tapAt(const Offset(195, 60));
    await _settle(tester);
    await _tap(tester, find.byTooltip('Surprise me'));
    expect(_look(tester).style, isNot(VideoStyle.field));
    expect(studio.store.look, _look(tester));
  });

  testWidgets('the gallery goes to any style at once', (tester) async {
    final studio = await _open(tester);
    await _tap(tester, find.byTooltip('All styles'));
    final gallery = find.byType(CustomScrollView);
    Finder inGallery(Finder finder) =>
        find.descendant(of: gallery, matching: finder);
    // It opens on the shelf of the style in use.
    expect(inGallery(find.text('Stars')), findsOneWidget);
    await tester.tap(inGallery(find.text('Script')));
    await _settle(tester);
    final tile = inGallery(find.text('Quiet white'));
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: inGallery(find.byType(Scrollable)).first,
    );
    await _tap(tester, tile);
    await _settle(tester);
    expect(find.byType(CustomScrollView), findsNothing);
    expect(_look(tester).style, VideoStyle.minimal);
    expect(studio.store.look, _look(tester));
  });

  testWidgets('the occasions open on the nearest, with its own verse', (
    tester,
  ) async {
    await _open(
      tester,
      day: const OccasionDay(daysToRamadan: 38),
      wholeText: true,
    );
    await _tap(tester, find.text('Occasions'));
    expect(_look(tester).style, VideoStyle.ramadan);
    final verse = find.bySemanticsLabel(RegExp('^Verse: '));
    expect(find.bySemanticsLabel(RegExp('^From: ')), findsNothing);
    await _tap(tester, verse);
    await _tap(tester, find.text('Surah Al-Baqarah, verse 186'));
    expect(
      find.bySemanticsLabel('Verse: Surah Al-Baqarah, verse 186'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Motion'));
    expect(
      find.bySemanticsLabel(RegExp('^From: Al-Baqarah 3')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('another reading, numbered otherwise, has no occasions', (
    tester,
  ) async {
    await _open(tester, riwaya: QuranRiwaya.warsh);
    expect(find.text('Script'), findsOneWidget);
    expect(find.text('Occasions'), findsNothing);
  });

  testWidgets('the occasions fit a small phone with large text', (
    tester,
  ) async {
    await _open(
      tester,
      locale: 'ar',
      textScale: 2,
      size: const Size(320, 568),
      wholeText: true,
    );
    await _tap(tester, find.text('مناسبات'));
    expect(tester.takeException(), isNull);
    // Back up to the film, which has left the screen.
    await tester.drag(find.text('مناسبات'), const Offset(0, 900));
    await _settle(tester);
    expect(_look(tester).style, VideoStyle.friday);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the film gives way to a picture under the gallery', (
    tester,
  ) async {
    await _open(tester);
    final film = find.byType(FilmStage, skipOffstage: false);
    expect(film, findsOneWidget);
    await _tap(tester, find.byIcon(Icons.grid_view_rounded));
    expect(film, findsNothing);
    await tester.tapAt(const Offset(195, 20));
    await _settle(tester);
    expect(film, findsOneWidget);
  });

  testWidgets('the gallery fits a small phone with large text', (tester) async {
    await _open(tester, locale: 'ar', textScale: 2, size: const Size(320, 568));
    await _tap(tester, find.byTooltip('كل الأشكال'));
    expect(tester.takeException(), isNull);
    expect(find.text('نجوم'), findsWidgets);
  });

  testWidgets('a tap plays it with its recitation, from the start', (
    tester,
  ) async {
    final studio = await _open(tester);
    await tester.tap(find.byType(FilmStage));
    await _settle(tester);
    expect(studio.voices.asked.single.$1, 7);
    expect(studio.player.playedUrls.single.path, endsWith('7.wav'));
    expect(tester.widget<FilmStage>(find.byType(FilmStage)).run, 1);
    await tester.tap(find.byType(FilmStage));
    await _settle(tester);
    expect(studio.player.stopCalls, 1);
  });

  testWidgets('says when the recitation cannot be had', (tester) async {
    final studio = await _open(tester);
    studio.voices.failure = Exception('offline');
    await _tap(tester, find.text('Make the video'));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(studio.encoder.size, isNull);
  });

  /// Makes a silent film, until [done].
  Future<void> make(WidgetTester tester, bool Function() done) async {
    await _tap(tester, find.bySemanticsLabel(RegExp('^Reciter: ')));
    await tester.tap(find.text('No sound'));
    await _settle(tester);
    await tester.runAsync(() async {
      await tester.ensureVisible(find.text('Make the video'));
      await tester.pump();
      await tester.tap(find.text('Make the video'));
      for (var i = 0; i < 1500 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    await _settle(tester);
  }

  testWidgets('a film is saved to the photos, and shared after that', (
    tester,
  ) async {
    final studio = await _open(tester);
    studio.sharer.failure = Exception('full');
    final save = find.text('Save to photos');
    // The making began in real time, and what follows it goes on there.
    Future<void> press(Finder finder) async {
      await tester.tap(finder);
      for (var i = 0; i < 3; i++) {
        await _settle(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await _settle(tester);
    }

    await make(tester, () => save.evaluate().isNotEmpty);
    expect(find.text('The video is ready'), findsOneWidget);

    await press(save);
    expect(
      find.text('The video could not be saved to your photos'),
      findsOneWidget,
    );
    studio.sharer.failure = null;
    await press(save);
    expect(find.text('The video is in your photos'), findsOneWidget);
    expect(studio.sharer.saved, hasLength(1));
    expect(save, findsNothing);

    await press(find.text('Share'));
    expect(studio.sharer.shared.single.$1, studio.sharer.saved.single);
    await tester.tapAt(const Offset(195, 20));
    await _settle(tester);
    expect(find.text('Share'), findsNothing);
    expect(studio.encoder.finished, 1);
  });

  testWidgets('where it cannot be saved, the film is shared at once', (
    tester,
  ) async {
    final studio = await _open(tester);
    studio.sharer.saves = false;
    await _tap(tester, find.bySemanticsLabel(RegExp('^Reciter: ')));
    await tester.tap(find.text('No sound'));
    await _settle(tester);
    expect(find.bySemanticsLabel('Reciter: No sound'), findsOneWidget);
    studio.encoder.failAt = null;
    await tester.runAsync(() async {
      await tester.ensureVisible(find.text('Make the video'));
      await tester.pump();
      await tester.tap(find.text('Make the video'));
      for (var i = 0; i < 1500 && studio.sharer.shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
        if (i == 20) expect(find.text('Cancel'), findsOneWidget);
      }
    });
    expect(studio.sharer.shared.single.$2, 'Surah Al-Baqarah, verse 3');
    expect(studio.encoder.finished, 1);
    expect(studio.encoder.audio, isNull);
    await _settle(tester);
    expect(find.text('Make the video'), findsOneWidget);
  });

  testWidgets('a little larger text breaks no word and hides no choice', (
    tester,
  ) async {
    await _open(
      tester,
      locale: 'ar',
      textScale: 1.3,
      size: const Size(384, 832),
    );
    final heights = <double>{};
    for (final name in ['طبيعة', 'مساجد', 'حركة', 'خط']) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byType(GlassSegments<VideoFamily>),
          matching: find.text(name),
        ),
      );
      expect(text.size.width, lessThanOrEqualTo(384 / 4));
      heights.add(text.size.height);
      // One line: twice as tall would be a word broken in two.
      expect(text.size.height, lessThan(2 * 14 * 1.3 * 1.35), reason: name);
    }
    expect(heights, hasLength(1), reason: 'all in one size');
    // The last row of choices is above the button without scrolling.
    final button = tester.getTopLeft(find.byType(GlassShareButton)).dy;
    for (final field in find.byType(GlassField).evaluate()) {
      final box = field.renderObject! as RenderBox;
      expect(
        box.localToGlobal(Offset(0, box.size.height)).dy,
        lessThanOrEqualTo(button),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with large text, in Arabic', (tester) async {
    await _open(tester, locale: 'ar', textScale: 2, size: const Size(320, 568));
    await _tap(tester, find.text('طبيعة'));
    expect(tester.takeException(), isNull);
  });
}
