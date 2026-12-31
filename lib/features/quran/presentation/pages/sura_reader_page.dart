import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_sheet.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/hides_bar_on_scroll.dart';
import 'package:mynewapp/core/widgets/ornament_divider.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_structure.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/quran/presentation/pages/reciter_picker_page.dart';
import 'package:mynewapp/features/quran/presentation/pages/tafsir_edition_picker_page.dart';
import 'package:mynewapp/features/quran/presentation/pages/translation_edition_picker_page.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/reader_companion.dart';
import 'package:mynewapp/features/quran/presentation/state/qiraat_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_audio_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_content_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/word_compare_cubit.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_line_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_sheet.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_surah_header.dart';
import 'package:mynewapp/features/quran/presentation/widgets/playing_verse.dart';
import 'package:mynewapp/features/quran/presentation/widgets/qiraat_sheet.dart';
import 'package:mynewapp/features/quran/presentation/widgets/reading_options_sheet.dart';
import 'package:mynewapp/features/quran/presentation/widgets/recitation_bar.dart';
import 'package:mynewapp/features/quran/presentation/widgets/riwaya_words.dart';
import 'package:mynewapp/features/quran/presentation/widgets/tafsir_sheet.dart';
import 'package:mynewapp/features/quran/presentation/widgets/translation_block.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_flow.dart';
import 'package:mynewapp/features/quran/presentation/widgets/word_difference_sheet.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tips/presentation/tip_host.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/features/verse_video/presentation/pages/verse_video_page.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Opens the reader at [sura] (and [verse], if given), sharing the section's state.
void openSura(BuildContext context, int sura, {int verse = 1}) {
  final cubit = context.read<QuranCubit>();
  Navigator.of(context).push(
    appRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: SuraReaderPage(sura: sura, initialVerse: verse),
      ),
    ),
  );
}

/// The reader for one sura, in either of two layouts the reader chooses in `SettingsCubit`
/// ([QuranReadingMode]):
///
/// - **Mushaf** (default): the printed page, turned like a real mushaf. Opened at the page that
///   holds [sura]:[initialVerse]; swipe to turn the page. Each page is set as in a printed mushaf:
///   the verses run on as one justified paragraph, each ending with its number in a rosette, and a
///   sura that begins on the page gets its banner and opening line. With the default reading size
///   and text scale the page is fitted to the screen (pinned to the top), so it always shows whole,
///   like a page of paper; with another reading size it scrolls instead. The 15-line page then runs
///   its words on as a paragraph, still in the printed mushaf's page font (`MushafFlowPage`).
/// - **Verse by verse**: the same sura's verses, one block per verse, scrolled instead of paged, for
///   study rather than page-turning.
///
/// Both layouts show the same text, exactly as in the source; numbers, banners and page numbers are
/// drawn beside it and never added to it. Long-press a verse to bookmark it in either layout. The
/// reader remembers the verse it was on, regardless of which layout was showing.
class SuraReaderPage extends StatefulWidget {
  const SuraReaderPage({super.key, required this.sura, this.initialVerse = 1});

  final int sura;
  final int initialVerse;

  @override
  State<SuraReaderPage> createState() => _SuraReaderPageState();
}

enum _VerseSheetAction {
  bookmark,
  share,
  video,
  tafsir,
  listen,
  download,
  qiraat,
}

class _SuraReaderPageState extends State<SuraReaderPage>
    with SingleTickerProviderStateMixin {
  static final _structure = QuranStructure.madinah;

  late final QuranText _text = context.read<QuranCubit>().state.text!;

  /// The 15-line mushaf's lines, when this build has them (the page then follows the print line
  /// for line, see [MushafLayoutStyle]).
  late final MushafLines? _lines = context.read<QuranCubit>().state.lines;

  /// The pages that have any verse in the text (all 604 for the real file).
  late final List<int> _pages = [
    for (var page = 1; page <= QuranStructure.pageCount; page++)
      if (_structure.versesOnPage(_text, page).isNotEmpty) page,
  ];
  final _versesOnPage = <int, List<Verse>>{};
  late final PageController _controller;
  late int _index;

  List<Verse> _verses(int page) =>
      _versesOnPage[page] ??= _structure.versesOnPage(_text, page);

  /// Not null only when the owning `QuranCubit` was given a `QuranContentRepository`
  /// (`features.quranTranslations` on): translations, tafsir and recitation-audio content.
  QuranContentCubit? _contentCubit;

  /// Not null only when `features.quranAudio` is also on: playback for the recitation bar. Built
  /// fresh here (like [_contentCubit]) so it, and the player it owns, is disposed with the
  /// reader -- foreground playback only, see `docs/QURAN_API_REFACTOR_PLAN.md` flag D.
  QuranAudioCubit? _audioCubit;
  StreamSubscription<QuranAudioState>? _audioSub;

  /// The verse being recited, by the numbers of the reading it is in; its bar is there as long as
  /// there is one.
  VerseRef? _playingVerse;
  bool get _playing => _playingVerse != null;

  /// Not null only when `features.quranQiraat` is also on: per-verse recitation-variant
  /// comparisons, see flag F.
  QiraatCubit? _qiraatCubit;

  /// The reading on the page, once it is read from the app; null for Hafs, and while it is read.
  RiwayaText? _riwayaText;
  QuranRiwaya? _riwayaAsked;

  /// The reading chosen, in a build that has the others.
  QuranRiwaya get _riwaya {
    final cubit = context.read<QuranCubit>();
    return cubit.features.quranRiwayat && cubit.riwayat != null
        ? context.read<SettingsCubit>().state.quranRiwaya
        : QuranRiwaya.hafs;
  }

  /// The coloured word that is open.
  (VerseRef, int)? _word;

  /// Whether the page is a reading with its words that differ from Hafs in colour.
  bool get _coloured =>
      _riwayaText != null &&
      context.read<SettingsCubit>().state.quranRiwayaColours;

  bool _tipShown = false;

  /// What the colours are, the first time they are seen.
  Future<void> _tellColours() async {
    final settings = context.read<SettingsCubit>();
    if (_tipShown || settings.state.quranRiwayaTipSeen || !_coloured) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _tipShown = true;
    await showRiwayaTip(context);
    await settings.riwayaTipSeen();
  }

  /// The word beside what Hafs has there, to hear both.
  Future<void> _openWord(VerseRef place, WordDifference word) async {
    final riwaya = _riwayaText;
    if (riwaya == null) return;
    final quran = context.read<QuranCubit>();
    final content = quran.content;
    final player = quran.features.quranAudio ? quran.audioPlayerFactory : null;
    final library = context.read<RecitationDownloadsCubit?>()?.library;
    var (verse, words) = riwaya.heardAt(place, word);
    final hafs = _text.verse(place.sura, place.verse).text;
    final basmala = place.verse == 1
        ? leadingBasmala(_text, place.sura) ?? ''
        : '';
    final WordSpan(:first, :more) = word.hafs;
    var hafsHeard = word.hafsHeard ?? WordSpan(first + 1, more);
    final here = WordDifference.wordsOf(
      [for (final part in riwaya.partsOf(place)) part.words].join(' '),
    );
    final there = WordDifference.wordsOf(hafs.substring(basmala.length));
    (String, String)? before;
    if (WordDifference.isJoined(here[word.word]) &&
        words.first > 1 &&
        word.word > 0 &&
        hafsHeard.first > 1 &&
        first > 0) {
      before = (here[word.word - 1], there[first - 1]);
      words = words.withBefore;
      hafsHeard = hafsHeard.withBefore;
    }
    setState(() => _word = (place, word.word));
    await showWordDifference(
      context,
      riwaya: riwaya.riwaya,
      change: word.change,
      word: here[word.word],
      hafs: there.skip(first).take(more + 1).join(' '),
      before: before,
      listen: content == null || player == null || library == null
          ? null
          : () {
              // One voice at a time.
              unawaited(_audioCubit?.pause());
              return WordCompareCubit(content, player(), library, [
                (riwaya: riwaya.riwaya, verse: verse, words: words),
                (riwaya: QuranRiwaya.hafs, verse: place, words: hafsHeard),
              ]);
            },
    );
    if (mounted) setState(() => _word = null);
  }

  Future<void> _readRiwaya(QuranRiwaya riwaya) async {
    if (_riwayaAsked == riwaya) return;
    _riwayaAsked = riwaya;
    _riwayaText = null;
    if (riwaya == QuranRiwaya.hafs) return;
    try {
      final text = await context.read<QuranCubit>().riwayat!.load(riwaya);
      if (mounted && _riwayaAsked == riwaya) {
        setState(() => _riwayaText = text);
      }
    } on Object {
      if (!mounted || _riwayaAsked != riwaya) return;
      // Never another reading under this one's name.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.quranRiwayaUnavailable)),
      );
      await context.read<SettingsCubit>().setQuranRiwaya(QuranRiwaya.hafs);
    }
  }

  @override
  void initState() {
    super.initState();
    final start = widget.initialVerse.clamp(1, _text.versesIn(widget.sura));
    context.read<QuranCubit>().setLastRead(VerseRef(widget.sura, start));
    final place = VerseRef(widget.sura, start);
    final target = _pageOf(place);
    _index = _pages.lastIndexWhere((page) => page <= target).clamp(0, 604);
    _controller = PageController(initialPage: _index);
    _full = AnimationController(vsync: this);
    final quranCubit = context.read<QuranCubit>();
    final content = quranCubit.content;
    if (content != null) {
      _contentCubit = QuranContentCubit(content);
      _qiraatCubit = QiraatCubit(content);
    }
    final audioPlayerFactory = quranCubit.audioPlayerFactory;
    if (content != null && audioPlayerFactory != null) {
      final downloads = context.read<RecitationDownloadsCubit?>();
      final audio = QuranAudioCubit(
        content,
        audioPlayerFactory(),
        library: downloads?.library,
        keepListened: () => downloads?.state.keepListened ?? false,
        onKept: downloads?.refresh,
      );
      _audioCubit = audio;
      _audioSub = audio.stream.listen(_onAudio);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell brings its bar back whenever a page above this one closes.
    TickerMode.valuesOf(context);
    ModalRoute.of(context);
    if (_playing) _tellShell();
  }

  void _onAudio(QuranAudioState state) {
    final before = _playingVerse;
    final now = state.verse;
    if (now == before || !mounted) return;
    setState(() {
      _playingVerse = now;
      _companionAway = false;
    });
    if (before == null || now == null) {
      _settleFull();
      _tellShell();
    } else {
      _follow(before, now);
    }
  }

  /// Where the reader's pages have a verse being recited.
  VerseRef _placeOf(VerseRef playing) =>
      _riwayaText?.placeOf(playing.sura, playing.verse) ?? playing;

  int _pageOf(VerseRef verse) =>
      _lines?.pageOf(verse) ?? _structure.pageOf(verse);

  /// Turns the page with the recitation, unless the reader has turned to another one.
  void _follow(VerseRef before, VerseRef now) {
    if (!_controller.hasClients ||
        _pageOf(_placeOf(before)) != _pages[_index]) {
      return;
    }
    final index = _pages.indexOf(_pageOf(_placeOf(now)));
    if (index < 0 || index == _index) return;
    if (context.reduceMotion) return _controller.jumpToPage(index);
    _controller.animateToPage(
      index,
      duration: AppMotion.medium,
      curve: AppMotion.standard,
    );
  }

  @override
  void dispose() {
    _audioSub?.cancel();
    unawaited(_audioCubit?.close());
    _qiraatCubit?.close();
    _contentCubit?.close();
    _controller.dispose();
    _full.dispose();
    super.dispose();
  }

  void _openTranslationPicker(BuildContext context) {
    final cubit = _contentCubit;
    if (cubit == null) return;
    Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const TranslationEditionPickerPage(),
        ),
      ),
    );
  }

  void _openTafsirPicker(BuildContext context) {
    final cubit = _contentCubit;
    if (cubit == null) return;
    Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const TafsirEditionPickerPage(),
        ),
      ),
    );
  }

  /// Two buttons, whatever is switched on: to listen, and how the text is shown.
  List<Widget> _actions(BuildContext context) {
    final features = context.watch<QuranCubit>().features;
    final options = IconButton(
      tooltip: context.l10n.quranReadingOptions,
      icon: const AppIcon(Icons.tune),
      onPressed: () => _openOptions(context),
    );
    return [
      if (_audioCubit != null && features.quranAudio)
        TipTarget(
          tip: Tip.recitation,
          child: IconButton(
            tooltip: context.l10n.quranRecitation,
            icon: const AppIcon(Icons.headphones),
            onPressed: () => _openReciterPicker(context),
          ),
        ),
      if (features.quranRiwayat && context.read<QuranCubit>().riwayat != null)
        TipTarget(tip: Tip.riwayat, child: options)
      else
        options,
      const SizedBox(width: AppSpacing.sm),
    ];
  }

  Future<void> _openOptions(BuildContext context) async {
    final settings = context.read<SettingsCubit>();
    final features = context.read<QuranCubit>().features;
    final chosen = await showReadingOptions(
      context,
      settings: settings.state,
      riwayat:
          features.quranRiwayat && context.read<QuranCubit>().riwayat != null,
      // Pages of the mushaf have no room for one.
      translations:
          _contentCubit != null &&
          features.quranTranslations &&
          settings.state.quranReadingMode == QuranReadingMode.verseByVerse,
      tafsir: _contentCubit != null && features.quranTafsir,
    );
    if (!context.mounted) return;
    switch (chosen) {
      case ReadingOption.mushaf:
        await settings.setQuranReadingMode(QuranReadingMode.mushaf);
      case ReadingOption.verseByVerse:
        await settings.setQuranReadingMode(QuranReadingMode.verseByVerse);
      case ReadingOption.riwaya:
        final riwaya = await showRiwayaPicker(
          context,
          current: settings.state.quranRiwaya,
        );
        if (riwaya == null) return;
        // Each reading has its own reciters.
        if (riwaya != settings.state.quranRiwaya) {
          unawaited(_audioCubit?.stop());
        }
        await settings.setQuranRiwaya(riwaya);
      case ReadingOption.translation:
        _openTranslationPicker(context);
      case ReadingOption.tafsir:
        _openTafsirPicker(context);
      case null:
    }
  }

  Future<void> _openReciterPicker(BuildContext context) async {
    final cubit = _contentCubit;
    if (cubit == null) return;
    final riwaya = _riwaya;
    await Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ReciterPickerPage(riwaya: riwaya),
        ),
      ),
    );
    if (!mounted) return;
    await _audioCubit?.changeReciter(
      this.context.read<SettingsCubit>().state.reciterOf(riwaya),
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _index = index;
      _companionAway = false;
    });
    final first = _verses(_pages[index]).first;
    context.read<QuranCubit>().setLastRead(VerseRef(first.sura, first.number));
  }

  Future<void> _verseActions(Verse verse) async {
    final l10n = context.l10n;
    final cubit = context.read<QuranCubit>();
    final place = VerseRef(verse.sura, verse.number);
    final marked = cubit.isBookmarked(place);
    final features = cubit.features;
    final tafsirEditionId = _contentCubit != null && features.quranTafsir
        ? context.read<SettingsCubit>().state.quranTafsirEditionId
        : null;
    final tafsirEditionName = context
        .read<SettingsCubit>()
        .state
        .quranTafsirEditionName;
    // What is compared is Hafs.
    final riwaya = _riwaya;
    final hafs = riwaya == QuranRiwaya.hafs;
    // The same words by the number their reading gives them, which its recordings go by.
    final number = hafs ? verse.number : _riwayaText?.numberOf(place);
    final recited = VerseRef(verse.sura, number ?? verse.number);
    final reciterId =
        _audioCubit != null && features.quranAudio && number != null
        ? context.read<SettingsCubit>().state.reciterOf(riwaya)
        : null;
    final downloads = context.read<RecitationDownloadsCubit?>();
    final sharer = number == null ? null : context.read<ImageSharer?>();
    final videos = number == null ? null : context.read<VerseVideoServices?>();
    final reading = hafs ? null : _riwayaText;
    final qiraatOn = _qiraatCubit != null && features.quranQiraat && hafs;
    final title =
        '${suraName(context, verse.sura)} · '
        '${l10n.quranVerseLabel(context.digits.format(recited.verse))}';
    // The same options sheet as the rest of the app, titled with the verse it acts on.
    final action = await showOptionsSheet<_VerseSheetAction>(
      context,
      title: title,
      options: [
        SheetOption(
          value: _VerseSheetAction.bookmark,
          label: marked ? l10n.quranBookmarkRemove : l10n.quranBookmarkAdd,
          icon: marked ? Icons.bookmark_remove : Icons.bookmark_add,
        ),
        if (sharer != null)
          SheetOption(
            value: _VerseSheetAction.share,
            label: l10n.verseShare,
            icon: Icons.share,
          ),
        if (videos != null)
          SheetOption(
            value: _VerseSheetAction.video,
            label: l10n.verseVideo,
            icon: Icons.movie_creation_outlined,
          ),
        if (tafsirEditionId != null)
          SheetOption(
            value: _VerseSheetAction.tafsir,
            label: l10n.quranTafsirRead,
            icon: Icons.menu_book_outlined,
          ),
        if (reciterId != null)
          SheetOption(
            value: _VerseSheetAction.listen,
            label: l10n.quranListen,
            icon: Icons.headphones,
          ),
        if (reciterId != null &&
            downloads != null &&
            downloads.library.find(reciterId, recited) == null)
          SheetOption(
            value: _VerseSheetAction.download,
            label: l10n.quranVerseDownload,
            icon: Icons.download_rounded,
          ),
        if (qiraatOn)
          SheetOption(
            value: _VerseSheetAction.qiraat,
            label: l10n.quranQiraat,
            icon: Icons.compare_arrows,
          ),
      ],
    );
    switch (action) {
      case _VerseSheetAction.bookmark:
        await cubit.toggleBookmark(place);
      case _VerseSheetAction.share:
        if (mounted) {
          await openCardStudio(
            context,
            (_) => VerseCardPage(
              text: reading?.ownVerses ?? _text,
              lines: reading == null ? _lines : null,
              verse: recited,
              riwaya: riwaya,
              opening: _basmalaOver(_text, place.sura, reading),
              sharer: sharer!,
            ),
          );
        }
      case _VerseSheetAction.video:
        unawaited(_audioCubit?.stop());
        if (mounted) {
          await openCardStudio(
            context,
            (_) => VerseVideoPage(
              text: reading?.ownVerses ?? _text,
              lines: reading == null ? _lines : null,
              verse: recited,
              riwaya: riwaya,
              services: videos!,
              chooseReciter: _contentCubit == null ? null : _openReciterPicker,
            ),
          );
        }
      case _VerseSheetAction.listen:
        await _audioCubit!.play(
          reciterId: reciterId!,
          verse: recited,
          firstVerse: 1,
          lastVerse: RecitationSizes.versesIn(verse.sura, riwaya),
        );
      case _VerseSheetAction.download:
        downloads!.downloadVerse(reciterId!, recited);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.quranVerseDownloading)));
        }
      case _VerseSheetAction.tafsir:
        if (mounted) {
          await showTafsirSheet(
            context,
            contentCubit: _contentCubit!,
            editionId: tafsirEditionId!,
            editionName: tafsirEditionName ?? '',
            verse: place,
            title: title,
          );
        }
      case _VerseSheetAction.qiraat:
        if (mounted) {
          await showQiraatSheet(
            context,
            cubit: _qiraatCubit!,
            verse: place,
            title: title,
          );
        }
      case null:
        break;
    }
  }

  /// Whether the companion (the khatma) is showing under the page, in the navigation bar's place.
  bool _companionShown = false;

  /// Slid away while a page longer than the screen is scrolled down, like the navigation bar.
  bool _companionAway = false;

  /// The page alone: no title bar, the whole screen, and only a small circle to come back. The
  /// choice is kept, and holds while there is a companion and nothing is being recited.
  bool get _focused =>
      _companionShown &&
      !_playing &&
      context.read<SettingsCubit>().state.quranFullPage;

  /// From the page among its bars (0) to the page alone (1).
  late final AnimationController _full;

  void _setFocused(bool on) {
    context.read<SettingsCubit>().setQuranFullPage(on: on);
    setState(() {});
    _settleFull();
  }

  void _settleFull() {
    _full.animateTo(
      _focused ? 1 : 0,
      duration: context.motion(AppMotion.medium),
      curve: AppMotion.standard,
    );
  }

  /// The room under the page when it is alone: the system's own, or the navigation bar's while a
  /// screen reader keeps that in place.
  double _fullInset(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.accessibleNavigation) return media.padding.bottom;
    // From the view: inside the shell the system's part is already counted into the bar's.
    final view = View.of(context);
    return math.min(
      media.padding.bottom,
      view.viewPadding.bottom / view.devicePixelRatio,
    );
  }

  void _setCompanionShown(bool shown) {
    if (!mounted) return;
    if (_companionShown != shown) {
      setState(() {
        _companionShown = shown;
      });
      // It opens the way it was left, without a movement.
      _full.value = _focused ? 1 : 0;
    }
    _tellShell();
  }

  /// Something of the reader's is in the navigation bar's place: the companion, or the recitation.
  bool get _barTaken => _companionShown || _playing;

  void _tellShell() {
    // After the frame: the shell brings its bar back whenever a page opens or closes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      BarVisibilityNotification(visible: !_barTaken).dispatch(context);
    });
  }

  void _goToPage(int page) {
    final index = _pages.indexOf(page);
    if (index >= 0) _controller.jumpToPage(index);
  }

  /// [page] with the companion, or the recitation while it plays, under it. It lies in the room every page leaves for the
  /// navigation bar, so the mushaf keeps its size; where there is no such room, or the bar stays
  /// for a screen reader, it gets room of its own.
  Widget _withBar(
    BuildContext context,
    Widget page, {
    ReaderCompanion? companion,
  }) {
    if (companion == null && _audioCubit == null) return page;
    final beside = companion?.call(
      ReaderPlace(
        page: _pages[_index],
        focused: _focused,
        setFocused: _setFocused,
        setShown: _setCompanionShown,
        goTo: _goToPage,
      ),
    );
    const height = ReaderCompanionScope.height;
    final media = MediaQuery.of(context);
    final room = media.padding.bottom;
    final inPlace = room >= height && !media.accessibleNavigation;
    const gap = AppSpacing.sm;
    final low = inPlace ? room - height : room + gap;
    // Where the circle lies on the page alone: beside the page's number.
    final inset = _fullInset(context);
    final column = math.min(media.size.width, AppSizes.contentMaxWidth);
    final sheet = MushafSheet(
      room: MushafSheet.margin.deflateSize(
        Size(column, media.size.height - media.padding.top - inset),
      ),
    );
    final aside = (media.size.width - column) / 2;
    final circle =
        sheet.buttonInset +
        Offset(
          aside + MushafSheet.margin.left,
          inset + MushafSheet.margin.bottom,
        );
    return Stack(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(
            end: inPlace
                // The recitation is lower than the bar it replaces, so the page gets the rest.
                ? (_playing ? low + RecitationBar.height : room)
                : _barTaken
                ? low + (_playing ? RecitationBar.height : height) + gap
                : room,
          ),
          duration: context.motion(AppMotion.medium),
          curve: AppMotion.standard,
          builder: (context, bottom, child) => MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: bottom),
            ),
            child: child!,
          ),
          child: page,
        ),
        AnimatedBuilder(
          animation: _full,
          builder: (context, child) => PositionedDirectional(
            start: lerpDouble(21, circle.dx, _full.value),
            end: 21,
            bottom: lerpDouble(low, circle.dy, _full.value),
            child: child!,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.contentMaxWidth,
              ),
              child: AnimatedSlide(
                offset: _companionAway && !media.accessibleNavigation
                    ? const Offset(0, 2)
                    : Offset.zero,
                duration: context.motion(AppMotion.medium),
                curve: AppMotion.standard,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Still there under the recitation: it counts the pages.
                    if (beside != null)
                      Offstage(offstage: _playing, child: beside),
                    if (_playing)
                      RecitationBar(
                        onChooseReciter: () => _openReciterPicker(context),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The mode last built, so switching mode can resync the other layout's position once (not on
  /// every rebuild).
  QuranReadingMode? _lastBuiltMode;

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<SettingsCubit>().state.quranReadingMode;
    unawaited(_readRiwaya(_riwaya));
    final previous = _lastBuiltMode;
    _lastBuiltMode = mode;
    if (mode == QuranReadingMode.verseByVerse && _companionShown) {
      // The companion goes along with pages only; the navigation bar is back without it.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _setCompanionShown(false),
      );
    }
    if (mode == QuranReadingMode.mushaf &&
        previous == QuranReadingMode.verseByVerse) {
      // Coming back from verse-by-verse: jump the mushaf page to wherever reading got to there,
      // via the same path a swipe would use, so `_index` and the last-read mark stay in step.
      final current = context.read<QuranCubit>().state.lastRead;
      if (current != null) {
        final target = _structure.pageOf(current);
        final page = _pages.lastIndexWhere((p) => p <= target).clamp(0, 604);
        if (page != _index) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _controller.jumpToPage(page);
          });
        }
      }
    }
    var body = mode == QuranReadingMode.verseByVerse
        ? _withBar(context, Builder(builder: _buildVerseByVerse))
        : _withBar(
            context,
            Builder(builder: _buildMushaf),
            companion: ReaderCompanionScope.maybeOf(context),
          );
    body = PlayingVerse(verse: _playingVerse, child: body);
    context.select((SettingsCubit c) => c.state.quranRiwayaColours);
    if (_coloured) {
      body = RiwayaWords(onWord: _openWord, chosen: _word, child: body);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_tellColours());
      });
    }
    final audioCubit = _audioCubit;
    if (audioCubit != null) {
      body = BlocProvider.value(value: audioCubit, child: body);
    }
    final qiraatCubit = _qiraatCubit;
    if (qiraatCubit != null) {
      body = BlocProvider.value(value: qiraatCubit, child: body);
    }
    final contentCubit = _contentCubit;
    if (contentCubit != null) {
      body = BlocProvider.value(value: contentCubit, child: body);
    }
    // Reading the mushaf, the bar steps aside while the text scrolls down.
    return NotificationListener<BarVisibilityNotification>(
      onNotification: (notification) {
        if (!_barTaken) return false;
        // The companion is in the bar's place, so it is what steps aside.
        if (_companionAway == notification.visible) {
          setState(() => _companionAway = !notification.visible);
        }
        return true;
      },
      child: HidesBarOnScroll(child: TipHost(child: body)),
    );
  }

  /// Sharing starts from the verse itself, so the tip lights some lines of the page,
  /// low enough to be text on a sura's opening page too.
  Widget _shareTip(Widget pages) => context.read<ImageSharer?>() == null
      ? pages
      : TipTarget(
          tip: Tip.shareVerse,
          area: (size) => Rect.fromLTWH(
            AppSpacing.sm,
            size.height * 0.361,
            size.width - 2 * AppSpacing.sm,
            size.height * 0.146,
          ),
          child: pages,
        );

  Widget _buildMushaf(BuildContext context) {
    final colors = AppColors.of(context);
    final appDirection = Directionality.of(context);
    final first = _verses(_pages[_index]).first;
    final juz = _structure.juzOf(VerseRef(first.sura, first.number));
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedBuilder(
      animation: _full,
      builder: (context, body) => Scaffold(
        backgroundColor: colors.readingSurface,
        appBar: _full.value == 1
            ? null
            : _LeavingBar(
                gone: _full.value,
                top: top,
                child: AppBar(
                  backgroundColor: colors.readingSurface,
                  title: _ReaderTitle(
                    sura: first.sura,
                    juz: juz,
                    riwaya: _riwaya,
                  ),
                  actions: _actions(context),
                ),
              ),
        body: body,
      ),
      child: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: ContentWidth(
          // Pages turn the way the mushaf does: the next page is to the left.
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: _shareTip(
              PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) => Directionality(
                  textDirection: appDirection,
                  child: _MushafPageView(
                    page: _pages[index],
                    verses: _verses(_pages[index]),
                    lines: _lines?.page(_pages[index]),
                    glyphs: _lines?.glyphs,
                    text: _text,
                    riwaya: _riwaya,
                    riwayaText: _riwayaText,
                    onVerseActions: _verseActions,
                    full: _full,
                    fullInset: _fullInset(this.context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerseByVerse(BuildContext context) {
    final colors = AppColors.of(context);
    final current = context.watch<QuranCubit>().state.lastRead;
    final verseHere = current != null && current.sura == widget.sura
        ? current.verse
        : widget.initialVerse;
    final juz = _structure.juzOf(VerseRef(widget.sura, verseHere));
    final features = context.watch<QuranCubit>().features;
    // A stale saved choice from before a flag was last off must not reach `TranslationBlock`,
    // which needs `_contentCubit` provided above it.
    final settings = context.watch<SettingsCubit>().state;
    final translationsOn = _contentCubit != null && features.quranTranslations;
    final translationEditionId = translationsOn
        ? settings.quranTranslationEditionId
        : null;
    return Scaffold(
      backgroundColor: colors.readingSurface,
      appBar: AppBar(
        backgroundColor: colors.readingSurface,
        title: _ReaderTitle(sura: widget.sura, juz: juz, riwaya: _riwaya),
        actions: _actions(context),
      ),
      body: _riwaya != QuranRiwaya.hafs && _riwayaText == null
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: _VerseByVerseView(
                key: ValueKey((widget.sura, _riwaya)),
                riwaya: _riwayaText,
                sura: widget.sura,
                initialVerse: verseHere,
                text: _text,
                onVerseActions: _verseActions,
                translationEditionId: translationEditionId,
                translationEditionName: settings.quranTranslationEditionName,
              ),
            ),
    );
  }
}

/// The basmala set over [sura]. In the other readings that is so for al-Fatihah too, where it is
/// not counted as a verse.
String? _basmalaOver(QuranText text, int sura, RiwayaText? riwaya) =>
    sura == 1 && riwaya != null
    ? text.sura(1).first.text
    : leadingBasmala(text, sura);

/// The sura, and the juz under it.
class _ReaderTitle extends StatelessWidget {
  const _ReaderTitle({
    required this.sura,
    required this.juz,
    required this.riwaya,
  });

  final int sura;
  final int juz;

  /// Named unless it is Hafs, so that nobody reads another without knowing.
  final QuranRiwaya riwaya;

  @override
  Widget build(BuildContext context) => SizedBox(
    // The bar stays as tall as it is when the text is large.
    height: kToolbarHeight,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(suraName(context, sura)),
          Text(
            [
              context.l10n.quranJuz(context.digits.format(juz)),
              if (riwaya != QuranRiwaya.hafs) riwayaName(context.l10n, riwaya),
            ].join(' · '),
            style: AppTypography.of(context).meta,
          ),
        ],
      ),
    ),
  );
}

/// The verses of one sura, one block per verse, scrolled instead of paged, for study rather than
/// page-turning. Same text, same font, same bookmark/long-press rules as the mushaf view (reuses
/// `VerseFlow` one verse at a time); only the layout differs. Tracks which verse is nearest the top
/// of the viewport as "last read", the same role the mushaf view's current page plays.
class _VerseByVerseView extends StatefulWidget {
  const _VerseByVerseView({
    super.key,
    required this.sura,
    required this.initialVerse,
    required this.text,
    required this.onVerseActions,
    this.riwaya,
    this.translationEditionId,
    this.translationEditionName,
  });

  final int sura;
  final int initialVerse;
  final QuranText text;
  final void Function(Verse verse) onVerseActions;

  /// The reading shown; Hafs when null.
  final RiwayaText? riwaya;

  /// The chosen translation edition, if any (`null` shows no translation); its name is shown as
  /// a credit under each verse's translation.
  final int? translationEditionId;
  final String? translationEditionName;

  @override
  State<_VerseByVerseView> createState() => _VerseByVerseViewState();
}

class _VerseByVerseViewState extends State<_VerseByVerseView> {
  final _viewportKey = GlobalKey();
  final _verseKeys = <int, GlobalKey>{};

  /// Known by the first of its verses, or the one to open at if that is in it.
  GlobalKey _keyFor(List<Verse> block) {
    final opened = block.any((v) => v.number == widget.initialVerse);
    return _verseKeys[opened ? widget.initialVerse : block.first.number] ??=
        GlobalKey();
  }

  /// One block per verse; the places that [riwaya] reads as one verse are together.
  static List<List<Verse>> _blocks(List<Verse> verses, RiwayaText? riwaya) {
    if (riwaya == null) {
      return [
        for (final verse in verses) [verse],
      ];
    }
    final blocks = <List<Verse>>[];
    var open = false;
    for (final verse in verses) {
      final parts = riwaya.partsOf(VerseRef(verse.sura, verse.number));
      if (parts.isEmpty) continue;
      if (!open) blocks.add([]);
      blocks.last.add(verse);
      open = parts.last.number == null;
    }
    return blocks;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialVerse > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToInitial());
    }
  }

  VerseRef? _playing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final before = _playing;
    final now = _playing = PlayingVerse.of(context);
    if (before == null || now == null || now == before) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Only a verse near the screen is built, so a reader who has scrolled away stays there.
      final place =
          widget.riwaya?.placeOf(now.sura, now.verse)?.verse ?? now.verse;
      final target = mounted ? _verseKeys[place]?.currentContext : null;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.15,
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.standard,
      );
    });
  }

  void _scrollToInitial() {
    if (!mounted) return;
    final target = _verseKeys[widget.initialVerse]?.currentContext;
    if (target != null) Scrollable.ensureVisible(target, alignment: 0.1);
  }

  void _onScrollEnd() {
    final viewport =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.attached) return;
    int? nearest;
    var nearestDistance = double.infinity;
    for (final entry in _verseKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final distance = box
          .localToGlobal(Offset.zero, ancestor: viewport)
          .dy
          .abs();
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = entry.key;
      }
    }
    if (nearest != null) {
      context.read<QuranCubit>().setLastRead(VerseRef(widget.sura, nearest));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scale = context.select((SettingsCubit c) => c.state.readingScale);
    final bookmarks = context.select((QuranCubit c) => c.state.bookmarks);
    final style = quranTextStyle(context, scale: scale);
    final riwaya = widget.riwaya;
    final blocks = _blocks(widget.text.sura(widget.sura), riwaya);
    final basmala = _basmalaOver(widget.text, widget.sura, riwaya);
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _onScrollEnd();
        return false;
      },
      child: SizedBox(
        key: _viewportKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
          children: [
            _SuraBanner(sura: widget.sura),
            const SizedBox(height: AppSpacing.md),
            if (basmala != null)
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(basmala, textAlign: TextAlign.center, style: style),
              ),
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0) const OrnamentDivider(),
              Padding(
                key: _keyFor(blocks[i]),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: VerseFlow(
                        verses: blocks[i],
                        riwaya: riwaya,
                        style: riwaya == null
                            ? style
                            : style.forRiwaya(riwaya.riwaya),
                        bookmarks: bookmarks,
                        onVerseActions: widget.onVerseActions,
                        skipFromFirst: i == 0 ? (basmala ?? '') : '',
                      ),
                    ),
                    if (widget.translationEditionId != null)
                      for (final verse in blocks[i])
                        TranslationBlock(
                          key: ValueKey(
                            '${widget.translationEditionId}-${verse.number}',
                          ),
                          editionId: widget.translationEditionId!,
                          editionName: widget.translationEditionName ?? '',
                          verse: VerseRef(verse.sura, verse.number),
                        ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The title bar while it goes up and fades to leave the page alone; [gone] is 0 with all of it
/// there. The page follows its foot.
class _LeavingBar extends StatelessWidget implements PreferredSizeWidget {
  const _LeavingBar({
    required this.gone,
    required this.top,
    required this.child,
  });

  final double gone;

  /// The status bar's height, which stays.
  final double top;
  final Widget child;

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight * (1 - gone));

  @override
  Widget build(BuildContext context) => ClipRect(
    child: OverflowBox(
      alignment: Alignment.bottomCenter,
      minHeight: kToolbarHeight + top,
      maxHeight: kToolbarHeight + top,
      child: Opacity(opacity: 1 - gone, child: child),
    ),
  );
}

/// One mushaf page.
class _MushafPageView extends StatelessWidget {
  const _MushafPageView({
    required this.page,
    required this.verses,
    required this.lines,
    required this.text,
    required this.riwaya,
    required this.riwayaText,
    required this.onVerseActions,
    required this.full,
    required this.fullInset,
    this.glyphs,
  });

  final int page;
  final List<Verse> verses;

  /// The mushaf's lines as QCF V2 glyphs, drawn in the print's own page fonts once those are
  /// loaded; null when this build does not have them.
  final MushafGlyphs? glyphs;

  /// The page's lines in the 15-line mushaf; null when this build does not have them.
  final List<MushafLine>? lines;
  final QuranText text;

  /// The reading chosen, and its text once it is there (never for Hafs).
  final QuranRiwaya riwaya;
  final RiwayaText? riwayaText;
  final void Function(Verse verse) onVerseActions;

  /// From the page among its bars (0) to the page alone on the screen (1).
  final Animation<double> full;

  /// The room left under the page when it is alone.
  final double fullInset;

  /// The space round the page, down to the screen's edge as the page is left alone.
  EdgeInsets _space(double padding) => MushafSheet.margin.copyWith(
    bottom:
        MushafSheet.margin.bottom +
        lerpDouble(padding, math.min(padding, fullInset), full.value)!,
  );

  /// The widest the page grows when the phone is turned on its side.
  static const _landscapeMaxWidth = 720.0;

  /// Fits [page] to the screen. Upright, the whole page is scaled to the space above the floating
  /// navigation bar. On its side that space is so short the page would shrink to a postage stamp, so
  /// it is scaled to the width instead (the lines stay fifteen, only larger) and scrolls.
  Widget _fitted(BuildContext context, Widget page) {
    final padding = MushafSheet.margin.withBottomInset(context);
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _landscapeMaxWidth),
            child: SizedBox(
              width: double.infinity,
              child: FittedBox(fit: BoxFit.fitWidth, child: page),
            ),
          ),
        ),
      );
    }
    // The page is fitted to the space above the floating navigation bar.
    final bottom = MediaQuery.paddingOf(context).bottom;
    return AnimatedBuilder(
      animation: full,
      builder: (context, child) =>
          Padding(padding: _space(bottom), child: child),
      child: FittedBox(alignment: Alignment.topCenter, child: page),
    );
  }

  /// The fifteen [lines] over the page's number, upright. Alone on the screen the sheet is as tall
  /// as the screen. Only its layout follows the movement: the lines are not built again.
  Widget _sheet(BuildContext context, {required Widget lines}) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      child: _PageNumber(page: page),
    );
    return AnimatedBuilder(
      animation: full,
      builder: (context, child) => Padding(
        padding: _space(bottom),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sheet = MushafSheet(room: constraints.biggest);
            final column = Column(
              children: [
                Expanded(child: child!),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: sheet.numberRow(full.value),
                  child: Center(child: number),
                ),
              ],
            );
            return FittedBox(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: sheet.width,
                height: sheet.height(full.value),
                child: column,
              ),
            );
          },
        ),
      ),
      child: lines,
    );
  }

  /// The width the page is laid out at, then scaled to the screen: about fifteen lines of the Quran
  /// font at [_fitFontSize], as in the printed page.
  static const _designWidth = MushafSheet.lineWidth;
  static const _fitFontSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final scale = context.select((SettingsCubit c) => c.state.readingScale);
    final markerStyle = context.select(
      (SettingsCubit c) => c.state.ayahMarkerStyle,
    );
    final headerStyle = context.select(
      (SettingsCubit c) => c.state.surahHeaderStyle,
    );
    final layoutStyle = context.select(
      (SettingsCubit c) => c.state.mushafLayoutStyle,
    );
    final bookmarks = context.select((QuranCubit c) => c.state.bookmarks);
    if (riwaya != QuranRiwaya.hafs && riwayaText == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final fitted =
        scale == 1 && MediaQuery.textScalerOf(context).scale(10) == 10;
    final pageLines = lines;
    // The 15-line page is a sheet of paper scaled whole to the screen, so the system text size
    // does not change it (the page never wraps); only a larger in-app reading size asks for the
    // running paragraph instead.
    // It is the print of Hafs; the other readings run as a paragraph.
    if (riwaya == QuranRiwaya.hafs &&
        scale == 1 &&
        pageLines != null &&
        layoutStyle == MushafLayoutStyle.madinah15) {
      final linePage = QcfPageFontsBuilder(
        page: page,
        lines: pageLines,
        pageCount: MushafLines.pageCount,
        builder: (context, qcf) => MushafLinePage(
          lines: pageLines,
          page: page,
          width: _designWidth,
          bookmarks: bookmarks,
          markerStyle: markerStyle,
          glyphs: glyphs?.page(page),
          basmalaGlyphs: glyphs?.basmala,
          qcf: glyphs == null ? null : qcf,
          onVerseActions: (ref) =>
              onVerseActions(text.verse(ref.sura, ref.verse)),
        ),
      );
      if (MediaQuery.orientationOf(context) == Orientation.portrait) {
        return _sheet(context, lines: linePage);
      }
      return _fitted(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            linePage,
            const SizedBox(height: AppSpacing.sm),
            _PageNumber(page: page),
          ],
        ),
      );
    }
    final style = fitted
        ? quranTextStyle(
            context,
            scale: 1,
          ).copyWith(fontSize: _fitFontSize, height: 1.85)
        : quranTextStyle(context, scale: scale);

    // The verses of each sura on the page; a sura that begins here also gets its banner.
    final groups = <List<Verse>>[];
    for (final verse in verses) {
      if (groups.isNotEmpty && groups.last.first.sura == verse.sura) {
        groups.last.add(verse);
      } else {
        groups.add([verse]);
      }
    }
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups) ...[
          if (group.first.number == 1) ...[
            headerStyle == SurahHeaderStyle.madinah
                ? MushafSuraHeader(sura: group.first.sura)
                : _SuraBanner(sura: group.first.sura),
            const SizedBox(height: AppSpacing.sm),
          ],
          // Quran text is right to left whatever the interface language.
          Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (group.first.number == 1 &&
                    _basmalaOver(text, group.first.sura, riwayaText) != null)
                  Text(
                    _basmalaOver(text, group.first.sura, riwayaText)!,
                    textAlign: TextAlign.center,
                    style: style,
                  ),
                VerseFlow(
                  verses: group,
                  riwaya: riwayaText,
                  style: style.forRiwaya(riwaya),
                  bookmarks: bookmarks,
                  onVerseActions: onVerseActions,
                  skipFromFirst: group.first.number == 1
                      ? (leadingBasmala(text, group.first.sura) ?? '')
                      : '',
                  markerStyle: markerStyle,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        _PageNumber(page: page),
      ],
    );
    if (fitted) {
      return _fitted(context, SizedBox(width: _designWidth, child: content));
    }
    final flowLines = lines;
    final pageGlyphs = glyphs;
    // At another reading size the 15-line page's words run on as a paragraph, still in the printed
    // mushaf's page font; only while that font cannot be had is the page set in the bundled one.
    if (riwaya == QuranRiwaya.hafs &&
        flowLines != null &&
        pageGlyphs != null &&
        layoutStyle == MushafLayoutStyle.madinah15) {
      final fontSize = MediaQuery.textScalerOf(
        context,
      ).scale(quranTextStyle(context, scale: scale).fontSize!);
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
        child: QcfPageFontsBuilder(
          page: page,
          lines: flowLines,
          pageCount: MushafLines.pageCount,
          builder: (context, qcf) => qcf == null
              ? content
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MushafFlowPage(
                      lines: flowLines,
                      glyphs: pageGlyphs.page(page),
                      basmalaGlyphs: pageGlyphs.basmala,
                      qcf: qcf,
                      fontSize: fontSize,
                      bookmarks: bookmarks,
                      onVerseActions: (ref) =>
                          onVerseActions(text.verse(ref.sura, ref.verse)),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _PageNumber(page: page),
                  ],
                ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
      child: content,
    );
  }
}

/// The page number at the foot of the page, in a small gold-edged pill. Read as "Page n".
class _PageNumber extends StatelessWidget {
  const _PageNumber({required this.page});

  final int page;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Semantics(
        container: true,
        label: context.l10n.quranPage(context.digits.format(page)),
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.gold, width: AppBorders.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              context.digits.format(page),
              style: AppTypography.of(context).meta,
            ),
          ),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      eightPointStar(size.center(Offset.zero), size.shortestSide / 2),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// The banner at the head of a sura, like the cartouche above the first verses of a mushaf page: a
/// framed band with the sura's title between two stars. Nothing here is Quran text.
class _SuraBanner extends StatelessWidget {
  const _SuraBanner({required this.sura});

  final int sura;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget star() => ExcludeSemantics(
      child: CustomPaint(
        size: const Size.square(AppSpacing.lg),
        painter: _StarPainter(colors.gold),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.goldSoft.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: colors.gold, width: AppBorders.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            star(),
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                child: Text(
                  context.l10n.quranSuraTitle(suraName(context, sura)),
                  textAlign: TextAlign.center,
                  style: AppTypography.of(context).editorialTitle,
                ),
              ),
            ),
            star(),
          ],
        ),
      ),
    );
  }
}
