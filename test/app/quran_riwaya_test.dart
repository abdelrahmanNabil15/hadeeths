import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_paragraph.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../support/fake_backend.dart';
import '../support/quran_fakes.dart';
import '../support/quran_reader.dart';
import '../support/test_app.dart';

/// Placeholder words, **not Quran text**, in the places of [placeholderQuran]. In sura 2 the first
/// two places are one verse of this reading.
class _FakeRiwayaSource implements RiwayaSource {
  _FakeRiwayaSource({this.fail = false});

  final bool fail;

  @override
  Future<RiwayaText> load(QuranRiwaya riwaya) async {
    if (fail) throw const QuranUnavailable('test');
    final lines = StringBuffer();
    for (var s = 1; s <= placeholderVerseCounts.length; s++) {
      final merged = s == 2 || s == 1 ? 1 : 0;
      for (var v = s == 1 ? 2 : 1; v <= placeholderVerseCounts[s - 1]; v++) {
        final end = s == 2 && v == 1 ? '' : ' #${v - merged}';
        lines.writeln('$s|$v|${riwaya.name} $s $v$end');
      }
    }
    return RiwayaText.parse(
      riwaya,
      '$lines',
      expectedPlaces: 23,
      expectedVerses: 22,
    );
  }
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
  FakeQuranAudioPlayer? player,
  AppSettings settings = const AppSettings(quranReciterId: 1),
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
    features: FeatureFlags(quran: true, quranAudio: true, quranRiwayat: on),
    quran: FakeQuranSource(),
    quranRiwayat: _FakeRiwayaSource(fail: fail),
    quranUserData: InMemoryQuranUserData(),
    quranContent: FakeQuranContentRepository(
      reciters: [
        ...placeholderReciters,
        for (final r in [_warsh, _qalun]) Reciter(id: r.id, name: r.latin),
      ],
    ),
    quranAudioPlayerFactory: () => player ?? FakeQuranAudioPlayer(),
  );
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
        quranReadingMode: QuranReadingMode.verseByVerse,
      ),
    );
    // Twelve places, eleven verses: the first two are one.
    expect(find.byType(VerseParagraph), findsNWidgets(11));
    await longPressVerse(tester, 'qalun 2 2');
    expect(find.textContaining(_l10n.quranVerseLabel('1')), findsWidgets);
    expect(find.text(_l10n.verseShare), findsNothing);
    await tester.tap(find.text(_l10n.quranBookmarkAdd));
    await tester.pumpAndSettle();
    // The same words are marked in Hafs, where they are verse 2.
    await _choose(tester, _l10n.quranRiwayaHafs);
    await longPressVerse(tester, placeholderVerse(2, 2));
    expect(find.text(_l10n.quranBookmarkRemove), findsOneWidget);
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
