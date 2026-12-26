import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_structure.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/mushaf_verses.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_painter.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_text.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_flow.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// What of the verses is shared.
enum _Share { image, page, text }

/// Shares a verse, or a few that follow each other: as picture cards in several designs, as the
/// whole mushaf page they are on, or as words. Long verses go on over several cards; a tap turns
/// them.
class VerseCardPage extends StatefulWidget {
  const VerseCardPage({
    super.key,
    required this.text,
    required this.verse,
    required this.sharer,
    this.lines,
    this.riwaya = QuranRiwaya.hafs,
    this.opening,
    this.haptics = const SystemHaptics(),
  });

  final QuranText text;
  final VerseRef verse;
  final ImageSharer sharer;

  /// The mushaf's lines; without them the verses are set as a paragraph.
  final MushafLines? lines;

  /// The reading [text] is in and [verse] is counted by.
  final QuranRiwaya riwaya;

  /// The line over the sura in a reading other than Hafs.
  final String? opening;
  final Haptics haptics;

  @override
  State<VerseCardPage> createState() => _VerseCardPageState();
}

class _VerseCardPageState extends State<VerseCardPage> {
  late final SettingsCubit _settings = context.read<SettingsCubit>();
  late VerseCardDesign _design = _settings.state.verseCardDesign;
  late CardFormat _format = _settings.state.verseCardStory
      ? CardFormat.story
      : CardFormat.post;
  late int _first = widget.verse.verse;
  late int _last = widget.verse.verse;
  _Share _share = _Share.image;
  int _page = 0;
  bool _busy = false;

  int get _sura => widget.verse.sura;

  /// The layouts of the verses now chosen; a new choice starts afresh.
  final _laidOut = <(VerseCardDesign, CardFormat), VerseCardBody>{};

  MushafPageFonts? _fonts;

  /// The pages whose fonts have been asked for.
  final _asked = <int>{};

  /// Whether the verses may be drawn: their fonts are here, or have had their time.
  bool _ready = false;
  Timer? _patience;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _fonts = MushafFontsScope.maybeOf(context);
    _fonts?.loadSuraNames().then((_) => _arrived(), onError: (Object _) {});
    _fetch();
  }

  @override
  void dispose() {
    _patience?.cancel();
    super.dispose();
  }

  /// The mushaf pages the chosen verses are on, and page 1 for the opening line.
  Set<int> get _pagesNeeded {
    final lines = widget.lines;
    if (lines == null) return const {};
    final first = lines.pageOf(VerseRef(_sura, _first));
    final end = lines.pageOf(VerseRef(_sura, _last));
    if (first == null || end == null) return const {};
    return {
      // The opening line is in page 1's font.
      if (_first == 1 || lines.page(first).any((l) => l is BasmalaLine)) 1,
      // The last verse may run on to the page after the one it begins on.
      for (var p = first; p <= end + 1 && p <= lines.pages; p++) p,
    };
  }

  /// Asks for the page fonts still missing. The verses wait for them a moment rather than show
  /// first in another script; without them (offline) the bundled mushaf font is used.
  void _fetch() {
    final fonts = _fonts;
    final missing = fonts == null
        ? const <int>{}
        : {
            for (final page in _pagesNeeded)
              if (fonts.loadedPageFamily(page) == null) page,
          };
    _ready = missing.isEmpty;
    if (_ready) return;
    _patience?.cancel();
    _patience = Timer(mushafFontPatience, () {
      if (mounted) setState(() => _ready = true);
    });
    for (final page in missing) {
      if (!_asked.add(page)) continue;
      fonts!
          .loadPage(page)
          .then(
            (_) => _arrived(),
            onError: (Object _) {
              _asked.remove(page);
            },
          );
    }
  }

  void _arrived() {
    if (!mounted) return;
    setState(() {
      _laidOut.clear();
      if (_pagesNeeded.every((p) => _fonts?.loadedPageFamily(p) != null)) {
        _ready = true;
      }
    });
  }

  String? _family(int page) => _fonts?.loadedPageFamily(page);

  /// The mushaf page the chosen verses begin on, whole.
  MushafSheet? get _sheet {
    final lines = widget.lines;
    final page = lines?.pageOf(VerseRef(_sura, _first));
    if (lines == null || page == null) return null;
    return MushafSheet.of(
      lines,
      page,
      width: VerseCardLayout.of(VerseCardDesign.mushaf, _format).width,
      family: _family,
      suraNames: _fonts?.loadedSuraNamesFamily,
    );
  }

  VerseCardPainter get _sheetCard {
    final l10n = context.l10n;
    final first = widget.lines!.firstVerseOn(
      widget.lines!.pageOf(VerseRef(_sura, _first))!,
    );
    return VerseCardPainter(
      design: VerseCardDesign.mushaf,
      format: _format,
      text: _ready ? _sheet! : _Waiting(_sheet!),
      page: 0,
      labels: _labels(
        0,
        1,
        juz: l10n.quranJuz(
          context.digits.format(QuranStructure.madinah.juzOf(first)),
        ),
        suraName: l10n.verseSura(suraName(context, first.sura)),
      ),
    );
  }

  /// The verses' own words, their numbers, and where they are from.
  String get _words {
    final hafs = widget.riwaya == QuranRiwaya.hafs;
    final inVerse = _first == 1 && hafs
        ? leadingBasmala(widget.text, _sura)
        : null;
    final opening = inVerse ?? (_first == 1 ? widget.opening : null);
    final verses = [
      for (var n = _first; n <= _last; n++)
        '${widget.text.verse(_sura, n).text} ﴿${arabicIndicDigits(n)}﴾',
    ].join(' ');
    return [
      if (opening != null) ...[
        opening,
        inVerse == null ? verses : verses.substring(opening.length + 1),
      ] else
        verses,
      '',
      _labels(0, 1).reference,
      if (hafs) 'tanzil.net' else riwayaName(context.l10n, widget.riwaya),
    ].join('\n');
  }

  VerseCardBody _textOn(VerseCardDesign design) =>
      _laidOut[(design, _format)] ??= _layOut(design, _last);

  VerseCardBody _layOut(VerseCardDesign design, int last, {int? first}) {
    final room = VerseCardLayout.of(design, _format).room;
    final lines = widget.lines;
    final mushaf = lines == null
        ? null
        : MushafVerses.of(
            lines,
            sura: _sura,
            from: first ?? _first,
            to: last,
            room: room,
            family: _family,
            // The mushaf card grows with its verses: a few are not blown up to fill it.
            largest: design == VerseCardDesign.mushaf ? 22 : 40,
          );
    return mushaf ??
        VerseCardText.of(
          widget.text,
          sura: _sura,
          from: first ?? _first,
          to: last,
          room: room,
          riwaya: widget.riwaya,
          opening: widget.opening,
        );
  }

  /// The last verse that still goes on the cards one share makes, when they begin at [first].
  int _furthest(int first) {
    final count = widget.text.versesIn(_sura);
    if (_share == _Share.text) return count;
    bool fits(int last) =>
        _layOut(_design, last, first: first).pageCount <=
        VerseCardText.mostPages;
    // Steps that double until they go too far, then back between the last two.
    var good = first, step = 4;
    while (good < count) {
      final next = math.min(count, good + step);
      if (fits(next)) {
        good = next;
        step *= 2;
        continue;
      }
      var bad = next;
      while (bad - good > 1) {
        final middle = (good + bad) ~/ 2;
        fits(middle) ? good = middle : bad = middle;
      }
      break;
    }
    return good;
  }

  Future<void> _pick({required bool first}) async {
    final l10n = context.l10n;
    final verse = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      builder: (context) => _VerseGrid(
        title:
            '${first ? l10n.verseFrom : l10n.verseTo} · '
            '${suraName(context, _sura)}',
        from: first ? 1 : _first,
        to: first ? widget.text.versesIn(_sura) : _furthest(_first),
        selected: first ? _first : _last,
      ),
    );
    if (verse == null || !mounted) return;
    first
        ? _choose(verse, math.max(verse, math.min(_last, _furthest(verse))))
        : _choose(_first, verse);
  }

  void _choose(int first, int last) {
    widget.haptics.selection();
    setState(() {
      _first = first;
      _last = last;
      _page = 0;
      _laidOut.clear();
      _fetch();
    });
  }

  void _keep() => unawaited(
    _settings.setVerseCard(_design, story: _format == CardFormat.story),
  );

  void _turn() {
    final pages = _textOn(_design).pageCount;
    if (pages < 2) return;
    widget.haptics.selection();
    setState(() => _page = (_page + 1) % pages);
  }

  String get _suraName => suraName(context, _sura);

  VerseCardLabels _labels(
    int page,
    int pages, {
    String? juz,
    String? suraName,
  }) {
    final l10n = context.l10n;
    final digits = context.digits;
    final sura = _suraName;
    return VerseCardLabels(
      juz: juz,
      suraName: suraName,
      published: l10n.cardPublished(l10n.appName),
      reference: _first == _last
          ? l10n.verseReference(digits.format(_first), sura)
          : l10n.verseReferenceRange(
              digits.format(_first),
              sura,
              digits.format(_last),
            ),
      direction: Directionality.of(context),
      sura: _sura,
      invitation: l10n.cardInvitation(l10n.appName),
      suraNames: _fonts?.loadedSuraNamesFamily,
      credit: widget.riwaya != QuranRiwaya.hafs
          ? riwayaName(l10n, widget.riwaya)
          : widget.lines == null
          ? 'tanzil.net'
          : null,
      page: pages == 1
          ? null
          : '${digits.format(page + 1)}/${digits.format(pages)}',
    );
  }

  VerseCardPainter _card(VerseCardDesign design, {required int page}) {
    final text = _textOn(design);
    return VerseCardPainter(
      design: design,
      format: _format,
      text: _ready ? text : _Waiting(text),
      page: page,
      labels: _labels(page, text.pageCount),
    );
  }

  int _pageOn(VerseCardDesign design) => design == _design ? _page : 0;

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.shareCardFailed;
    try {
      switch (_share) {
        case _Share.text:
          await widget.sharer.shareText(_words);
        case _Share.page:
          final card = _sheetCard;
          await widget.sharer.sharePngs([
            await card.png(),
          ], text: '${card.labels.suraName} · ${card.labels.juz}');
        case _Share.image:
          final text = _textOn(_design);
          final cards = [
            for (var i = 0; i < text.pageCount; i++) _card(_design, page: i),
          ];
          await widget.sharer.sharePngs([
            for (final card in cards) await card.png(),
          ], text: cards.first.labels.reference);
      }
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reference = _labels(0, 1).reference;
    return CardStudio(
      title: l10n.verseCardTitle,
      mood: VerseCardPainter.mood(
        _share == _Share.image ? _design : VerseCardDesign.mushaf,
      ),
      carousel: switch (_share) {
        _Share.text => _WordsPanel(words: _words),
        _Share.page => _alone(_sheetCard),
        _Share.image => CardCarousel(
          count: VerseCardDesign.values.length,
          initial: _design.index,
          aspectRatio: (i) {
            final design = VerseCardDesign.values[i];
            return _card(design, page: _pageOn(design)).size.aspectRatio;
          },
          label: l10n.greetingDesignLabel(
            _designName(l10n, _design),
            reference,
          ),
          onTapCurrent: _turn,
          onChanged: (i) {
            widget.haptics.selection();
            setState(() {
              _design = VerseCardDesign.values[i];
              _page = 0;
            });
            _keep();
          },
          itemBuilder: (context, i) {
            final design = VerseCardDesign.values[i];
            return CardFrame(painter: _card(design, page: _pageOn(design)));
          },
        ),
      },
      controls: _controls(l10n),
    );
  }

  Widget _alone(VerseCardPainter card) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Center(
      child: Semantics(
        image: true,
        label: '${card.labels.suraName}، ${card.labels.juz}',
        child: AspectRatio(
          aspectRatio: card.size.aspectRatio,
          child: CardFrame(painter: card),
        ),
      ),
    ),
  );

  Widget _controls(AppLocalizations l10n) {
    final digits = context.digits;
    final pages = _share == _Share.image ? _textOn(_design).pageCount : 1;
    final kind = GlassSegments<_Share>(
      selected: _share,
      haptics: widget.haptics,
      onSelected: (share) => setState(() {
        _share = share;
        _page = 0;
      }),
      options: [
        (_Share.image, l10n.verseShareImage, ''),
        if (widget.lines != null) (_Share.page, l10n.verseSharePage, ''),
        (_Share.text, l10n.verseShareText, ''),
      ],
    );
    final format = GlassSegments<CardFormat>(
      selected: _format,
      haptics: widget.haptics,
      onSelected: (format) {
        setState(() {
          _format = format;
          _page = 0;
        });
        _keep();
      },
      options: [
        (CardFormat.story, l10n.greetingStory, ''),
        (CardFormat.post, l10n.greetingPost, ''),
      ],
    );
    final share = GlassShareButton(
      label: pages == 1
          ? l10n.share
          : digits.localize(l10n.shareCardShareMany(pages)),
      busy: _busy || (!_ready && _share != _Share.text),
      onTap: _send,
    );
    const gap = SizedBox.square(dimension: AppSpacing.md);
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    Widget pair(Widget a, Widget b) => stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, gap, b],
          )
        : Row(
            children: [
              Expanded(child: a),
              gap,
              Expanded(child: b),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kind,
        gap,
        if (_share != _Share.page) ...[
          pair(
            _VersePicker(
              label: l10n.verseFrom,
              verse: '$_suraName ${digits.format(_first)}',
              onTap: () => _pick(first: true),
            ),
            _VersePicker(
              label: l10n.verseTo,
              verse: '$_suraName ${digits.format(_last)}',
              onTap: () => _pick(first: false),
            ),
          ),
          gap,
        ],
        // The mushaf card has one shape: its verses'.
        if (_share == _Share.image && _design != VerseCardDesign.mushaf)
          pair(format, share)
        else
          share,
      ],
    );
  }
}

String _designName(AppLocalizations l10n, VerseCardDesign design) =>
    switch (design) {
      VerseCardDesign.mushaf => l10n.verseDesignMushaf,
      VerseCardDesign.night => l10n.verseDesignNight,
      VerseCardDesign.mihrab => l10n.verseDesignMihrab,
      VerseCardDesign.emerald => l10n.verseDesignEmerald,
      VerseCardDesign.dawn => l10n.verseDesignDawn,
      VerseCardDesign.ivory => l10n.verseDesignIvory,
      VerseCardDesign.light => l10n.verseDesignLight,
    };

/// One end of the chosen verses; a tap opens the sura's verses to pick from.
class _VersePicker extends StatelessWidget {
  const _VersePicker({
    required this.label,
    required this.verse,
    required this.onTap,
  });

  final String label;
  final String verse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: size,
      height: 1.3,
      fontWeight: weight,
      color: SkyGlass.ink,
    );
    const radius = BorderRadius.all(Radius.circular(16));
    return Semantics(
      button: true,
      label: '$label: $verse',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: const Color(0x3D000000),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: style(AppTextSize.meta, FontWeight.w600),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          verse,
                          maxLines: 1,
                          style: style(AppTextSize.body, FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const AppIcon(Icons.expand_more, color: SkyGlass.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The verses of a sura by number, open at the one chosen now.
class _VerseGrid extends StatelessWidget {
  const _VerseGrid({
    required this.title,
    required this.from,
    required this.to,
    required this.selected,
  });

  final String title;
  final int from;
  final int to;
  final int selected;

  static const _tall = 56.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final digits = context.digits;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: AppTypography.of(context).heading),
            ),
          ),
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final across = math.max(4, constraints.maxWidth ~/ 72);
                final row = (selected - from) ~/ across;
                return GridView.builder(
                  shrinkWrap: true,
                  controller: ScrollController(
                    initialScrollOffset: math.max(0, row - 1) * _tall,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: across,
                    mainAxisExtent: _tall,
                  ),
                  itemCount: to - from + 1,
                  itemBuilder: (context, i) {
                    final verse = from + i;
                    final chosen = verse == selected;
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Semantics(
                        selected: chosen,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(verse),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.padded,
                            backgroundColor: chosen
                                ? scheme.primary
                                : scheme.surfaceContainerHighest,
                            foregroundColor: chosen
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(digits.format(verse)),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The verses as they will be sent in a message.
class _WordsPanel extends StatelessWidget {
  const _WordsPanel({required this.words});

  final String words;

  @override
  Widget build(BuildContext context) => ContentWidth(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: Material(
          color: const Color(0xFFFFFDF6),
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              words,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: AppFonts.quran,
                fontFamilyFallback: [AppFonts.ui],
                fontSize: 22,
                height: 2,
                color: Color(0xFF14110C),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// An empty field while the page's fonts are on their way, as tall as the verses will be.
class _Waiting implements VerseCardBody {
  const _Waiting(this.verses);

  final VerseCardBody verses;

  @override
  int get pageCount => verses.pageCount;

  @override
  double heightOf(int page) => verses.heightOf(page);

  @override
  void paint(Canvas canvas, int page, Rect room, Color ink, Color number) {}
}
