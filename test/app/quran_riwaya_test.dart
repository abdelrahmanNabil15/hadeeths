import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_paragraph.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/tips/data/prefs_tip_store.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_backend.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';

/// Placeholder words, **not Quran text**, in the places of [placeholderQuran]. In sura 2 the first
/// two places are one verse of this reading.
class _FakeRiwayaSource implements RiwayaSource {
  _FakeRiwayaSource({
    this.fail = false,
    this.differ = false,
    this.joined = false,
  });

  final bool fail;

  /// Whether each place has two words more, the first of which is not as in Hafs in the places
  /// (2:1), as another word, and (2:2), as another sound.
  final bool differ;

  /// Whether the word that is not as in Hafs is instead the last of (2:2), and begins with an alif
  /// that is not said after the word before.
  final bool joined;

  @override
  Future<RiwayaText> load(QuranRiwaya riwaya) async {
    if (fail) throw const QuranUnavailable('test');
    final lines = StringBuffer();
    for (var s = 1; s <= placeholderVerseCounts.length; s++) {
      final merged = s == 2 || s == 1 ? 1 : 0;
      for (var v = s == 1 ? 2 : 1; v <= placeholderVerseCounts[s - 1]; v++) {
        final end = s == 2 && v == 1 ? '' : ' #${v - merged}';
        lines.writeln(
          '$s|$v|${riwaya.name} $s $v${differ ? ' لفظ$v ${joined ? 'اخر$v' : 'آخر'}' : ''}$end',
        );
      }
    }
    return RiwayaText.parse(
      riwaya,
      '$lines',
      differences: !differ
          ? ''
          : joined
          ? '2|2|1b\n'
          : '2|1|0r\n2|2|0b@0+1\n',
      expectedPlaces: 23,
      expectedVerses: 22,
    );
  }
}

class _Sharer implements ImageSharer {
  final texts = <String>[];

  @override
  Future<void> shareText(String text) async => texts.add(text);

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async =>
      texts.add(text);
}

SuraRecitation _reciterOf(QuranRiwaya riwaya, String code) => SuraRecitations
    .all
    .firstWhere((r) => r.riwaya == riwaya && r.code.startsWith(code));
final _warsh = _reciterOf(QuranRiwaya.warsh, 'omar-');
final _qalun = _reciterOf(QuranRiwaya.qalun, 'ali-');

final _l10n = lookupAppLocalizations(const Locale('en'));

Future<InMemorySettingsRepository> _open(
  WidgetTester tester, {
  bool on = true,
  bool fail = false,
  bool differ = false,
  bool joined = false,
  FakeQuranContentRepository? content,
  FakeQuranAudioPlayer? player,
  AppSettings settings = const AppSettings(quranReciterId: 1),
  InMemoryQuranUserData? userData,
  bool openSura = true,
  ImageSharer? sharer,
  TipStore? tips,
}) async {
  tester.view.physicalSize = const Size(700, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = InMemorySettingsRepository(settings);
  await pumpApp(
    tester,
    FakeBackend(),
    locale: 'en',
    settings: settings,
    repository: repository,
    features: FeatureFlags(
      quran: true,
      quranAudio: true,
      quranRiwayat: on,
      shareCards: sharer != null,
    ),
    imageSharer: sharer,
    tips: tips,
    quran: FakeQuranSource(),
    quranRiwayat: _FakeRiwayaSource(fail: fail, differ: differ, joined: joined),
    quranUserData: userData ?? InMemoryQuranUserData(),
    quranContent:
        content ??
        FakeQuranContentRepository(
          reciters: [
            ...placeholderReciters,
            for (final r in [_warsh, _qalun]) Reciter(id: r.id, name: r.latin),
          ],
        ),
    recitations: FakeRecitationLibrary(),
    recitationDownloads: InMemoryRecitationDownloadsStore(),
    quranAudioPlayerFactory: () => player ?? FakeQuranAudioPlayer(),
  );
  if (!openSura) return repository;
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(_l10n.navQuran),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('2. ${SuraNames.latin(2)}'));
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _choose(WidgetTester tester, String riwaya) async {
  await chooseReadingOption(tester, _l10n, _l10n.quranRiwaya);
  await tester.pumpAndSettle();
  await tester.tap(find.text(riwaya).last);
  await tester.pumpAndSettle();
}

String _shown(WidgetTester tester) => tester
    .widgetList<VerseParagraph>(find.byType(VerseParagraph))
    .map((p) => p.text.toPlainText(includePlaceholders: false))
    .join();

void main() {
  testWidgets('the readings introduce themselves where they are chosen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final tips = PrefsTipStore(await SharedPreferences.getInstance());
    await _open(tester, tips: tips);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.tipNext));
    await tester.pumpAndSettle();
    expect(find.text(_l10n.tipRiwayatTitle), findsOneWidget);
    await tester.tap(find.text(_l10n.tipDone));
    await tester.pumpAndSettle();
    expect(tips.isSeen(Tip.riwayat), isTrue);
  });

  testWidgets('Warsh is chosen, named over the page, and shown in its font', (
    tester,
  ) async {
    final repository = await _open(tester);
    expect(find.byTooltip(_l10n.quranRecitation), findsOneWidget);
    await _choose(tester, _l10n.quranRiwayaWarsh);

    expect(repository.stored.quranRiwaya, QuranRiwaya.warsh);
    expect(find.textContaining(_l10n.quranRiwayaWarsh), findsOneWidget);
    expect(_shown(tester), contains('warsh 2 1'));
    expect(_shown(tester), isNot(contains(placeholderVerse(2, 1))));
    final paragraph = tester.widget<VerseParagraph>(
      find.byType(VerseParagraph).first,
    );
    expect(paragraph.text.style?.fontFamily, 'KFGQPCWarsh');
  });

  testWidgets('each riwaya has its own reciters, and keeps the one chosen', (
    tester,
  ) async {
    final repository = await _open(tester);
    await _choose(tester, _l10n.quranRiwayaWarsh);
    // The reciter chosen in Hafs does not recite Warsh.
    await longPressVerse(tester, 'warsh 2 3');
    expect(find.text(_l10n.quranListen), findsNothing);
    await tester.tapAt(const Offset(350, 20));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(_l10n.quranRecitation));
    await tester.pumpAndSettle();
    expect(
      find.text(_l10n.quranRecitersOf(_l10n.quranRiwayaWarsh)),
      findsOneWidget,
    );
    expect(find.textContaining(_warsh.latin), findsWidgets);
    expect(find.textContaining(_qalun.latin), findsNothing);
    expect(find.textContaining('Placeholder Reciter'), findsNothing);
    await tester.tap(find.text(_l10n.quranReciterChoose));
    await tester.pumpAndSettle();
    expect(repository.stored.quranReciterId, 1);
    expect(repository.stored.quranRiwayaReciters, {
      QuranRiwaya.warsh: _warsh.id,
    });
  });

  testWidgets('a recitation goes by the numbers of its own riwaya', (
    tester,
  ) async {
    final player = FakeQuranAudioPlayer();
    await _open(
      tester,
      player: player,
      settings: AppSettings(
        quranRiwaya: QuranRiwaya.warsh,
        quranRiwayaTipSeen: true,
        quranRiwayaReciters: {QuranRiwaya.warsh: _warsh.id},
      ),
    );
    await longPressVerse(tester, 'warsh 2 2');
    await tester.tap(find.text(_l10n.quranListen));
    await tester.pumpAndSettle();
    expect(player.playedUrls, [
      placeholderRecitationUrl(_warsh.id, const VerseRef(2, 1)),
    ]);
    // Verse 1 is in the first two places, and both are marked.
    List<String> marked() => [
      for (final paragraph in tester.widgetList<VerseParagraph>(
        find.byType(VerseParagraph),
      ))
        for (final span in (paragraph.text as TextSpan).children!)
          if (span is TextSpan && span.style?.backgroundColor != null)
            span.text!,
    ];
    expect(marked(), ['warsh 2 1', 'warsh 2 2']);
    // The bar names who is heard, not the reciter of Hafs.
    expect(find.textContaining(_warsh.latin), findsOneWidget);
    player.complete();
    await tester.pumpAndSettle();
    expect(marked(), ['warsh 2 3']);

    // Another reading has other reciters.
    await _choose(tester, _l10n.quranRiwayaHafs);
    expect(player.stopCalls, 1);
    expect(marked(), isEmpty);
  });

  testWidgets('its own verse numbers are shown, and kept places stay', (
    tester,
  ) async {
    await _open(
      tester,
      settings: const AppSettings(
        quranRiwaya: QuranRiwaya.qalun,
        quranRiwayaTipSeen: true,
        quranReadingMode: QuranReadingMode.verseByVerse,
      ),
    );
    // Twelve places, eleven verses: the first two are one.
    expect(find.byType(VerseParagraph), findsNWidgets(11));
    await longPressVerse(tester, 'qalun 2 2');
    expect(find.textContaining(_l10n.quranVerseLabel('1')), findsWidgets);
    await tester.tap(find.text(_l10n.quranBookmarkAdd));
    await tester.pumpAndSettle();
    // The same words are marked in Hafs, where they are verse 2.
    await _choose(tester, _l10n.quranRiwayaHafs);
    await longPressVerse(tester, placeholderVerse(2, 2));
    expect(find.text(_l10n.quranBookmarkRemove), findsOneWidget);
  });

  testWidgets('a verse is shared as this reading has it, and says so', (
    tester,
  ) async {
    final sharer = _Sharer();
    await _open(
      tester,
      sharer: sharer,
      settings: const AppSettings(
        quranRiwaya: QuranRiwaya.warsh,
        quranRiwayaTipSeen: true,
        quranReadingMode: QuranReadingMode.verseByVerse,
      ),
    );
    await longPressVerse(tester, 'warsh 2 5');
    await tester.tap(find.text(_l10n.verseShare));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The printed page is of Hafs.
    expect(find.text(_l10n.verseSharePage), findsNothing);
    await tester.tap(find.text(_l10n.verseShareText));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GlassShareButton));
    await tester.pumpAndSettle();
    final [words, _, reference, reading] = sharer.texts.single.split('\n');
    expect(words, 'warsh 2 5 ﴿٤﴾');
    expect(reference, _l10n.verseReference('4', SuraNames.latin(2)));
    expect(reading, _l10n.quranRiwayaWarsh);
  });

  group('outside the reader', () {
    const warsh = AppSettings(
      quranRiwaya: QuranRiwaya.warsh,
      quranRiwayaTipSeen: true,
    );
    // (2:5) in the Hafs count is verse 4 of this reading; (1:1) is none of its verses.
    InMemoryQuranUserData kept() => InMemoryQuranUserData()
      ..last = const VerseRef(2, 5)
      ..marks.addAll(const [VerseRef(1, 1), VerseRef(2, 5)]);

    Future<void> openIndex(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(_l10n.navQuran),
        ),
      );
      await tester.pumpAndSettle();
    }

    String at(int verse) => _l10n.quranContinueAt(SuraNames.latin(2), '$verse');

    testWidgets('kept places have the number the reader shows', (tester) async {
      await _open(tester, settings: warsh, userData: kept(), openSura: false);
      expect(find.text(at(4)), findsOneWidget);
      expect(find.text(at(5)), findsNothing);

      await openIndex(tester);
      expect(find.text(at(4)), findsOneWidget);
      // Al-Baqarah has one verse less in the Madani count.
      expect(find.text(_l10n.quranVerses(285)), findsOneWidget);

      await tester.tap(find.text(_l10n.quranBookmarks));
      await tester.pumpAndSettle();
      expect(find.text('${SuraNames.latin(2)} 2:4'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('warsh 2 5')).style?.fontFamily,
        'KFGQPCWarsh',
      );
      // The basmala keeps its words, and has no number.
      expect(find.text(SuraNames.latin(1)), findsOneWidget);
      expect(find.text(placeholderVerse(1, 1)), findsOneWidget);
    });

    testWidgets('a verse is gone to by the number of the reading', (
      tester,
    ) async {
      final data = kept();
      await _open(tester, settings: warsh, userData: data, openSura: false);
      await openIndex(tester);
      await tester.tap(find.text(_l10n.quranJump));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, '2');
      await tester.pump();
      expect(find.text(_l10n.quranJumpVerse('285')), findsOneWidget);
      await tester.enterText(fields.last, '7');
      await tester.pump();
      await tester.tap(find.text(_l10n.quranGo));
      await tester.pumpAndSettle();
      expect(data.last, const VerseRef(2, 8));
    });

    testWidgets('are by the Hafs count when the reading cannot be read', (
      tester,
    ) async {
      await _open(
        tester,
        settings: warsh,
        userData: kept(),
        fail: true,
        openSura: false,
      );
      expect(find.text(at(5)), findsOneWidget);
    });

    testWidgets('are by the Hafs count where the riwayat are not offered', (
      tester,
    ) async {
      await _open(
        tester,
        settings: warsh,
        userData: kept(),
        on: false,
        openSura: false,
      );
      expect(find.text(at(5)), findsOneWidget);
    });
  });

  group('the words that differ from Hafs', () {
    const settings = AppSettings(
      quranRiwaya: QuranRiwaya.warsh,
      quranRiwayaTipSeen: true,
    );

    Map<String, Color?> coloured(WidgetTester tester) {
      final found = <String, Color?>{};
      for (final paragraph in tester.widgetList<VerseParagraph>(
        find.byType(VerseParagraph),
      )) {
        paragraph.text.visitChildren((span) {
          if (span case TextSpan(
            :final text?,
            :final style?,
          ) when text.startsWith('لفظ')) {
            found[text] = style.color;
          }
          return true;
        });
      }
      return found;
    }

    Offset wordAt(WidgetTester tester, String word) {
      final paragraph = tester
          .renderObjectList<RenderParagraph>(find.byType(VerseParagraph))
          .firstWhere((p) => p.text.toPlainText().contains(word));
      final start = paragraph.text.toPlainText().indexOf(word);
      final box = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + word.length),
          )
          .first;
      return paragraph.localToGlobal(box.toRect().center);
    }

    Future<void> tapWord(WidgetTester tester, String word) async {
      await tester.tapAt(wordAt(tester, word));
      await tester.pumpAndSettle();
    }

    testWidgets('are in two colours, which are told once', (tester) async {
      final repository = await _open(tester, differ: true);
      expect(coloured(tester), isEmpty);
      await _choose(tester, _l10n.quranRiwayaWarsh);
      expect(coloured(tester), {
        'لفظ1': AppColors.light.otherWord,
        'لفظ2': AppColors.light.otherSound,
      });
      expect(find.text(_l10n.quranWordOther), findsOneWidget);
      expect(find.text(_l10n.quranSoundOther), findsOneWidget);
      await tester.tap(find.text(_l10n.quranWordTipDone));
      await tester.pumpAndSettle();
      expect(repository.stored.quranRiwayaTipSeen, isTrue);
      await _choose(tester, _l10n.quranRiwayaQalun);
      expect(find.text(_l10n.quranWordTipDone), findsNothing);
    });

    testWidgets('are put out of colour where the riwaya is chosen', (
      tester,
    ) async {
      final repository = await _open(tester, differ: true, settings: settings);
      await chooseReadingOption(tester, _l10n, _l10n.quranRiwaya);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.quranWordColoursNote), findsOneWidget);
      await tester.tap(find.text(_l10n.quranWordColours));
      await tester.pumpAndSettle();
      expect(repository.stored.quranRiwayaColours, isFalse);
      expect(coloured(tester), isEmpty);
      await tester.tapAt(const Offset(350, 20));
      await tester.pumpAndSettle();
      await tapWord(tester, 'لفظ1');
      expect(find.text(_l10n.quranWordListen), findsNothing);
    });

    testWidgets('open beside Hafs, to hear one then the other', (tester) async {
      final player = FakeQuranAudioPlayer();
      final content = FakeQuranContentRepository();
      await _open(
        tester,
        differ: true,
        settings: settings,
        player: player,
        content: content,
      );
      await tapWord(tester, 'لفظ2');
      expect(find.text(_l10n.quranSoundOther), findsOneWidget);
      expect(find.text('لفظ2', findRichText: true), findsOneWidget);
      // Two words of Hafs are in its place.
      expect(find.text('سطر تجريبي', findRichText: true), findsOneWidget);

      await tester.tap(find.text(_l10n.quranWordListen));
      await tester.pump();
      await tester.pump();
      expect(content.wordsAsked, const [
        // The places (2:1) and (2:2) are one verse here, and two words were before it.
        (QuranRiwaya.warsh, VerseRef(2, 1), WordSpan(3)),
        (QuranRiwaya.hafs, VerseRef(2, 2), WordSpan(1, 1)),
      ]);
      String heard() => player.playedUrls.last.path;
      expect(
        heard(),
        contains('${SuraRecitations.sameVoice(QuranRiwaya.warsh).$1}'),
      );
      player.complete();
      await tester.pumpAndSettle();
      expect(
        heard(),
        contains('${SuraRecitations.sameVoice(QuranRiwaya.hafs).$1}'),
      );
      player.complete();
      await tester.pumpAndSettle();
      expect(player.playedUrls, hasLength(2));
      // Heard again without being fetched again.
      await tester.tap(find.text(_l10n.quranWordListen));
      await tester.pumpAndSettle();
      expect(player.playedUrls, hasLength(3));
      expect(content.wordsAsked, hasLength(2));
    });

    testWidgets('are with the word before where they are said as one', (
      tester,
    ) async {
      final content = FakeQuranContentRepository();
      await _open(
        tester,
        differ: true,
        joined: true,
        settings: settings,
        content: content,
      );
      await tapWord(tester, 'اخر2');
      expect(find.text('لفظ2 اخر2', findRichText: true), findsOneWidget);
      expect(find.text('سطر تجريبي', findRichText: true), findsOneWidget);
      await tester.tap(find.text(_l10n.quranWordListen));
      await tester.pumpAndSettle();
      expect(content.wordsAsked, const [
        (QuranRiwaya.warsh, VerseRef(2, 1), WordSpan(3, 1)),
        (QuranRiwaya.hafs, VerseRef(2, 2), WordSpan(1, 1)),
      ]);
    });

    testWidgets('say when they cannot be heard, and can be tried again', (
      tester,
    ) async {
      final content = FakeQuranContentRepository()..failWords = true;
      final player = FakeQuranAudioPlayer();
      await _open(
        tester,
        differ: true,
        settings: settings,
        player: player,
        content: content,
      );
      await tapWord(tester, 'لفظ1');
      await tester.tap(find.text(_l10n.quranWordListen));
      await tester.pumpAndSettle();
      expect(
        find.text(
          failureMessage(_l10n, const Failure(FailureKind.noConnection)),
        ),
        findsOneWidget,
      );
      expect(player.playedUrls, isEmpty);
      content.failWords = false;
      await tester.tap(find.text(_l10n.quranWordListen));
      await tester.pumpAndSettle();
      expect(player.playedUrls, hasLength(1));
    });

    for (final theme in [ThemePreference.light, ThemePreference.dark]) {
      testWidgets('fit a small phone at twice the text size, ${theme.name}', (
        tester,
      ) async {
        await _open(
          tester,
          differ: true,
          settings: settings.copyWith(theme: theme),
        );
        // Opened on the tall screen of the tests, then seen on a small one.
        await tapWord(tester, 'لفظ1');
        tester.view.physicalSize = const Size(360, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final listen = find.text(_l10n.quranWordListen);
        await tester.ensureVisible(listen);
        await tester.pumpAndSettle();
        await tester.tap(listen);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('leave the long press to the verse', (tester) async {
      await _open(tester, differ: true, settings: settings);
      final word = wordAt(tester, 'لفظ1');
      await tester.longPressAt(word);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.quranBookmarkAdd), findsOneWidget);
      expect(find.text(_l10n.quranWordListen), findsNothing);
    });
  });

  testWidgets('a riwaya that cannot be read says so and leaves Hafs', (
    tester,
  ) async {
    final repository = await _open(tester, fail: true);
    await _choose(tester, _l10n.quranRiwayaWarsh);
    expect(find.text(_l10n.quranRiwayaUnavailable), findsOneWidget);
    expect(repository.stored.quranRiwaya, QuranRiwaya.hafs);
    expect(_shown(tester), contains(placeholderVerse(2, 1)));
  });

  testWidgets('a build without the riwayat shows Hafs, whatever was kept', (
    tester,
  ) async {
    await _open(
      tester,
      on: false,
      settings: const AppSettings(quranRiwaya: QuranRiwaya.warsh),
    );
    expect(_shown(tester), contains(placeholderVerse(2, 1)));
    expect(
      await offersReadingOption(tester, _l10n, _l10n.quranRiwaya),
      isFalse,
    );
  });
}
