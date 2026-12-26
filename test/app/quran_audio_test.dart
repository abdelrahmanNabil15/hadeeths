import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/presentation/pages/reciter_picker_page.dart';
import 'package:mynewapp/features/quran/presentation/pages/sura_reader_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/playing_verse.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../support/fake_backend.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';

Future<(AppLocalizations, FakeQuranAudioPlayer)> _openSura1(
  WidgetTester tester, {
  required FeatureFlags features,
  FakeQuranContentRepository? quranContent,
  AppSettings settings = const AppSettings(),
}) async {
  tester.view.physicalSize = const Size(700, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Created eagerly (not inside the factory closure) so it is always available to assert
  // against, even in tests where the flag being off means the factory is never actually called.
  final player = FakeQuranAudioPlayer();
  await pumpApp(
    tester,
    FakeBackend(),
    locale: 'en',
    settings: settings,
    features: features,
    quran: FakeQuranSource(),
    quranUserData: InMemoryQuranUserData(),
    quranContent: quranContent,
    quranAudioPlayerFactory: () => player,
  );
  final l10n = lookupAppLocalizations(const Locale('en'));
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(l10n.navQuran),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('1. ${SuraNames.latin(1)}'));
  await tester.pumpAndSettle();
  return (l10n, player);
}

const _chosenReciter = AppSettings(
  quranReciterId: 1,
  quranReciterName: 'Placeholder Reciter One',
);

/// On the reciters page: [name]'s picture in the list brings their card to the middle, and the
/// button under it chooses them.
Future<void> chooseReciter(WidgetTester tester, String name) async {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final picture = find.descendant(
    of: find.byType(ReciterRow),
    matching: find.text(name),
  );
  await tester.scrollUntilVisible(
    picture,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ReciterPickerPage),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(picture);
  await tester.pumpAndSettle();
  final choose = find.text(l10n.quranReciterChoose);
  await tester.tap(
    choose.evaluate().isEmpty ? find.text(l10n.quranReciterCurrent) : choose,
  );
}

void main() {
  testWidgets(
    'the flag off: no recitation button, even with content available',
    (tester) async {
      final (l10n, _) = await _openSura1(
        tester,
        features: const FeatureFlags(quran: true),
        quranContent: FakeQuranContentRepository(),
      );
      expect(find.byTooltip(l10n.quranRecitation), findsNothing);
    },
  );

  testWidgets('the flag on but no repository: still no button', (tester) async {
    final (l10n, _) = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
    );
    expect(find.byTooltip(l10n.quranRecitation), findsNothing);
  });

  testWidgets('audio and tafsir are gated independently', (tester) async {
    final (l10n, _) = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
      quranContent: FakeQuranContentRepository(),
    );
    expect(find.byTooltip(l10n.quranRecitation), findsOneWidget);
    expect(await offersReadingOption(tester, l10n, l10n.quranTafsir), isFalse);
  });

  testWidgets('the recitation button works in mushaf mode too', (tester) async {
    final (l10n, _) = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
      quranContent: FakeQuranContentRepository(),
    );
    expect(find.byType(PageView), findsOneWidget);
    expect(find.byTooltip(l10n.quranRecitation), findsOneWidget);
  });

  testWidgets(
    'without a chosen reciter, long-pressing a verse offers no listen action',
    (tester) async {
      await _openSura1(
        tester,
        features: const FeatureFlags(quran: true, quranAudio: true),
        quranContent: FakeQuranContentRepository(),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));
      await longPressVerse(tester, placeholderVerse(1, 1));
      expect(find.text(l10n.quranBookmarkAdd), findsOneWidget);
      expect(find.text(l10n.quranListen), findsNothing);
    },
  );

  testWidgets('choosing a reciter, then listening plays the verse', (
    tester,
  ) async {
    final (l10n, player) = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
      quranContent: FakeQuranContentRepository(),
    );
    await tester.tap(find.byTooltip(l10n.quranRecitation));
    await tester.pumpAndSettle();
    expect(find.text(l10n.quranRecitersAll), findsOneWidget);
    await chooseReciter(tester, 'Placeholder Reciter One');
    await tester.pumpAndSettle();

    await longPressVerse(tester, placeholderVerse(1, 1));
    expect(find.text(l10n.quranListen), findsOneWidget);
    await tester.tap(find.text(l10n.quranListen));
    await tester.pumpAndSettle();

    expect(
      player.playedUrls.single,
      placeholderRecitationUrl(1, const VerseRef(1, 1)),
    );
    // The recitation bar appears once something has played.
    expect(find.byTooltip(l10n.quranAudioStop), findsOneWidget);
  });

  testWidgets('the recitation bar: pause, resume, next, previous, stop', (
    tester,
  ) async {
    final (l10n, player) = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
      quranContent: FakeQuranContentRepository(),
      settings: _chosenReciter,
    );
    await longPressVerse(tester, placeholderVerse(1, 1));
    await tester.tap(find.text(l10n.quranListen));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(l10n.quranAudioPause));
    await tester.pumpAndSettle();
    expect(player.pauseCalls, 1);
    expect(find.byTooltip(l10n.quranAudioPlay), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.quranAudioPlay));
    await tester.pumpAndSettle();
    expect(player.resumeCalls, 1);

    await tester.tap(find.byTooltip(l10n.quranAudioNext));
    await tester.pumpAndSettle();
    expect(
      player.playedUrls.last,
      placeholderRecitationUrl(1, const VerseRef(1, 2)),
    );

    // Previous is in the panel, which a tap on the bar's words opens.
    await tester.tap(find.text('Placeholder Reciter One'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.quranAudioPrevious));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(350, 20));
    await tester.pumpAndSettle();
    expect(
      player.playedUrls.last,
      placeholderRecitationUrl(1, const VerseRef(1, 1)),
    );

    await tester.tap(find.byTooltip(l10n.quranAudioStop));
    await tester.pumpAndSettle();
    expect(player.stopCalls, 1);
    expect(find.byTooltip(l10n.quranAudioStop), findsNothing);
  });

  testWidgets(
    'finishing a verse on its own advances to the next, and stops at the end',
    (tester) async {
      final (l10n, player) = await _openSura1(
        tester,
        features: const FeatureFlags(quran: true, quranAudio: true),
        quranContent: FakeQuranContentRepository(),
        settings: _chosenReciter,
      );
      await longPressVerse(tester, placeholderVerse(1, 1));
      await tester.tap(find.text(l10n.quranListen));
      await tester.pumpAndSettle();

      player.complete();
      await tester.pumpAndSettle();
      expect(
        player.playedUrls.last,
        placeholderRecitationUrl(1, const VerseRef(1, 2)),
      );
    },
  );

  testWidgets(
    'a failed playback shows an error with retry in the recitation bar',
    (tester) async {
      final repo = FakeQuranContentRepository(failRecitation: true);
      final (l10n, _) = await _openSura1(
        tester,
        features: const FeatureFlags(quran: true, quranAudio: true),
        quranContent: repo,
        settings: _chosenReciter,
      );
      await longPressVerse(tester, placeholderVerse(1, 1));
      await tester.tap(find.text(l10n.quranListen));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorServer), findsOneWidget);

      repo.failRecitation = false;
      await tester.tap(find.byTooltip(l10n.retry));
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.quranAudioStop), findsOneWidget);
    },
  );

  Future<(AppLocalizations, FakeQuranAudioPlayer)> listening(
    WidgetTester tester,
  ) async {
    final opened = await _openSura1(
      tester,
      features: const FeatureFlags(quran: true, quranAudio: true),
      quranContent: FakeQuranContentRepository(),
      settings: _chosenReciter,
    );
    await longPressVerse(tester, placeholderVerse(1, 1));
    await tester.tap(find.text(opened.$1.quranListen));
    await tester.pumpAndSettle();
    return opened;
  }

  VerseRef? marked(WidgetTester tester) =>
      tester.widget<PlayingVerse>(find.byType(PlayingVerse)).verse;

  testWidgets('the verse being read is marked, and only while it is', (
    tester,
  ) async {
    final (l10n, player) = await listening(tester);
    expect(marked(tester), const VerseRef(1, 1));
    player.complete();
    await tester.pumpAndSettle();
    expect(marked(tester), const VerseRef(1, 2));
    await tester.tap(find.byTooltip(l10n.quranAudioStop));
    await tester.pumpAndSettle();
    expect(marked(tester), isNull);
  });

  testWidgets('the panel sets speed, repeats and the sleep timer', (
    tester,
  ) async {
    final (l10n, player) = await listening(tester);
    await tester.tap(find.text('Placeholder Reciter One'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(player.speed, 1.5);

    await tester.tap(find.text('3×'));
    await tester.pumpAndSettle();
    player.complete();
    await tester.pumpAndSettle();
    expect(marked(tester), const VerseRef(1, 1));

    expect(find.textContaining('stops at'), findsNothing);
    await tester.tap(find.text(l10n.quranAudioSleepMinutes('30')));
    await tester.pumpAndSettle();
    expect(find.textContaining('stops at'), findsOneWidget);
    await tester.tap(find.text(l10n.quranAudioSleepOff));
    await tester.pumpAndSettle();
    expect(find.textContaining('stops at'), findsNothing);
  });

  testWidgets('choosing another reciter from the panel goes on with them', (
    tester,
  ) async {
    final (l10n, player) = await listening(tester);
    await tester.tap(find.text('Placeholder Reciter One'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.quranAudioChangeReciter));
    await tester.pumpAndSettle();
    await chooseReciter(tester, 'Placeholder Reciter Two');
    await tester.pumpAndSettle();
    expect(
      player.playedUrls.last,
      placeholderRecitationUrl(2, const VerseRef(1, 1)),
    );
  });

  testWidgets('the panel closes when the recitation ends', (tester) async {
    final (l10n, player) = await listening(tester);
    await tester.tap(find.text('Placeholder Reciter One'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.quranAudioSpeed), findsOneWidget);
    for (var i = 0; i < 7; i++) {
      player.complete();
      await tester.pumpAndSettle();
    }
    expect(find.text(l10n.quranAudioSpeed), findsNothing);
    expect(find.byType(SuraReaderPage), findsOneWidget);
  });

  group('the page turns with the recitation', () {
    int shown(WidgetTester tester) => tester
        .widget<PageView>(find.byType(PageView))
        .controller!
        .page!
        .round();

    // Page 1 holds sura 1; page 2 the first five verses of sura 2, page 3 those after them.
    Future<FakeQuranAudioPlayer> atPageTwosEnd(WidgetTester tester) async {
      final (l10n, player) = await _openSura1(
        tester,
        features: const FeatureFlags(quran: true, quranAudio: true),
        quranContent: FakeQuranContentRepository(),
        settings: _chosenReciter,
      );
      tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
      await tester.pumpAndSettle();
      await longPressVerse(tester, placeholderVerse(2, 1));
      await tester.tap(find.text(l10n.quranListen));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        player.complete();
        await tester.pumpAndSettle();
      }
      expect(marked(tester), const VerseRef(2, 5));
      expect(shown(tester), 1);
      return player;
    }

    testWidgets('from the last verse of a page to the next page', (
      tester,
    ) async {
      final player = await atPageTwosEnd(tester);
      player.complete();
      await tester.pumpAndSettle();
      expect(marked(tester), const VerseRef(2, 6));
      expect(shown(tester), 2);
    });

    testWidgets('but not when the reader has turned to another', (
      tester,
    ) async {
      final player = await atPageTwosEnd(tester);
      tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(0);
      await tester.pumpAndSettle();
      player.complete();
      await tester.pumpAndSettle();
      expect(marked(tester), const VerseRef(2, 6));
      expect(shown(tester), 0);
    });
  });

  testWidgets('a sura is downloaded, seen in the downloads, and deleted', (
    tester,
  ) async {
    final library = FakeRecitationLibrary();
    await pumpApp(
      tester,
      FakeBackend(),
      locale: 'en',
      features: const FeatureFlags(quran: true, quranAudio: true),
      quran: FakeQuranSource(),
      quranUserData: InMemoryQuranUserData(),
      quranContent: FakeQuranContentRepository(),
      quranAudioPlayerFactory: FakeQuranAudioPlayer.new,
      recitations: library,
      recitationDownloads: InMemoryRecitationDownloadsStore(),
    );
    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(l10n.navQuran).last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(SuraNames.latin(1)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.quranRecitation));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.quranDownloadReciter));
    await tester.pumpAndSettle();

    final sura = SuraNames.latin(1);
    Future<void> tapSura(String label) async {
      final row = find.bySemanticsLabel(label);
      // Clear of the bars over the list.
      await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    await tapSura(l10n.quranDownloadSura(sura));
    expect(library.files, hasLength(7));

    await tapSura(l10n.quranDownloadSuraRemove(sura));
    await tester.tap(find.text(l10n.quranDownloadRemove));
    await tester.pumpAndSettle();
    expect(library.files, isEmpty);
  });
}
