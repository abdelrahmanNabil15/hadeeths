import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/state/load_status.dart';
import 'package:mynewapp/core/text/arabic_search.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/pages/recitation_downloads_page.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_content_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/glass_top_bar.dart';
import 'package:mynewapp/features/quran/presentation/widgets/reciter_art.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Every reciter the API has (owner's decision, 2026-10-17: none excluded), each a card of their
/// own to swipe through, by the name they are known by in Arabic and in English. The page takes a
/// breath of the colour of the card in the middle. Below, all of them: the well-known first, the
/// others by name, and a field to find one by either name.
class ReciterPickerPage extends StatefulWidget {
  const ReciterPickerPage({super.key, this.riwaya = QuranRiwaya.hafs});

  /// Only its own reciters are here.
  final QuranRiwaya riwaya;

  @override
  State<ReciterPickerPage> createState() => _ReciterPickerPageState();
}

class _ReciterPickerPageState extends State<ReciterPickerPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  /// The reciters in the order shown, and what they were made from.
  List<ReciterVoice> _voices = const [];
  (List<Reciter>, String)? _madeFrom;

  /// The card in the middle; null until one was moved there, and it is the reciter in use.
  int? _at;

  /// The way of reciting picked for each reciter, by place.
  final _recording = <int, int>{};

  /// Counts jumps from the list below, each of which starts the cards at another place.
  int _jumps = 0;

  @override
  void initState() {
    super.initState();
    context.read<QuranContentCubit>().loadReciters();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _choose(Reciter? reciter) {
    final settings = context.read<SettingsCubit>();
    if (widget.riwaya == QuranRiwaya.hafs) {
      settings.setQuranReciter(reciter?.id, name: reciter?.name);
    } else {
      settings.setRiwayaReciter(widget.riwaya, reciter?.id);
    }
    Navigator.of(context).pop();
  }

  /// Opens a page on which the reciters are still known.
  void _open(Widget page) {
    final content = context.read<QuranContentCubit>();
    Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => BlocProvider.value(value: content, child: page),
      ),
    );
  }

  List<ReciterVoice> _ordered(List<Reciter> reciters) {
    final language = context.apiLanguage;
    if (_madeFrom case (
      final of,
      final by,
    ) when identical(of, reciters) && by == language) {
      return _voices;
    }
    String name(ReciterVoice voice) => normalizeForSearch(
      language == 'ar'
          ? ReciterNames.arabic(voice.name)
          : ReciterNames.latin(voice.name),
    );
    final voices = ReciterVoice.of([
      for (final reciter in reciters)
        if (SuraRecitations.riwayaOf(reciter.id) == widget.riwaya) reciter,
    ]);
    _madeFrom = (reciters, language);
    // A card stays the reciter it was when the order changes.
    _at = null;
    _recording.clear();
    return _voices = [
      ...voices.where((v) => v.wellKnown),
      ...voices.where((v) => !v.wellKnown).toList()
        ..sort((a, b) => name(a).compareTo(name(b))),
    ];
  }

  /// The places of those with what is typed in either of their names.
  List<int> _found(List<ReciterVoice> voices) {
    // عبدالله and عبد الله are the same name.
    String bare(String text) =>
        normalizeForSearch(text).replaceAll(RegExp('[ -]'), '');
    final wanted = [
      for (final word in _search.text.trim().split(RegExp(r'\s+'))) bare(word),
    ];
    return [
      for (final (i, voice) in voices.indexed)
        if (bare(
              '${ReciterNames.arabic(voice.name)}'
              ' ${ReciterNames.latin(voice.name)}',
            )
            case final names when wanted.every(names.contains))
          i,
    ];
  }

  void _bring(int place) {
    const SystemHaptics().selection();
    _searchFocus.unfocus();
    setState(() {
      _search.clear();
      _at = place;
      _jumps++;
    });
    if (context.reduceMotion) return _scroll.jumpTo(0);
    _scroll.animateTo(0, duration: AppMotion.page, curve: AppMotion.standard);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final downloads = context.read<RecitationDownloadsCubit?>();
    final state = context.watch<QuranContentCubit>().state;
    final selectedId = context.watch<SettingsCubit>().state.reciterOf(
      widget.riwaya,
    );
    final top = MediaQuery.paddingOf(context).top + GlassTopBar.height;

    final voices = _ordered(state.reciters);
    final searching = _search.text.trim().isNotEmpty;
    final inUse = voices.indexWhere(
      (v) => v.recordings.any((r) => r.id == selectedId),
    );
    final at = _at ?? (inUse < 0 ? 0 : inUse);
    final look = voices.isEmpty ? null : voices[at].look;
    final light = scheme.brightness == Brightness.light;
    final glow = look == null
        ? scheme.surface
        : Color.lerp(scheme.surface, look.light, light ? 0.2 : 0.3)!;

    return Scaffold(
      body: AnimatedContainer(
        duration: context.motion(AppMotion.emphasis),
        curve: AppMotion.standard,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [glow, scheme.surface],
            stops: const [0.1, 0.75],
          ),
        ),
        child: Stack(
          children: [
            switch (state.reciterStatus) {
              LoadStatus.initial || LoadStatus.loading => Padding(
                padding: EdgeInsets.only(top: top),
                child: const ContentWidth(child: SkeletonList()),
              ),
              LoadStatus.failure => Padding(
                padding: EdgeInsets.only(top: top),
                child: ErrorView(
                  failure: state.reciterFailure!,
                  onRetry: () =>
                      context.read<QuranContentCubit>().loadReciters(),
                ),
              ),
              LoadStatus.success => LayoutBuilder(
                builder: (context, box) {
                  final large = MediaQuery.textScalerOf(context).scale(10) > 13;
                  final room =
                      math.min(box.maxWidth, AppSizes.contentMaxWidth) -
                      AppSpacing.lg * 2;
                  final across = large ? 2 : (room ~/ 116).clamp(3, 5);
                  SliverList rows(List<int> places) => SliverList.builder(
                    itemCount: (places.length / across).ceil(),
                    itemBuilder: (context, row) => ContentWidth(
                      child: ReciterRow(
                        across: across,
                        voices: [
                          for (final place
                              in places.skip(row * across).take(across))
                            (
                              voice: voices[place],
                              current: place == inUse,
                              onTap: () => _bring(place),
                            ),
                        ],
                      ),
                    ),
                  );
                  final known = voices.where((v) => v.wellKnown).length;
                  final found = searching ? _found(voices) : const <int>[];
                  return CustomScrollView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(padding: EdgeInsets.only(top: top)),
                      if (voices.isNotEmpty && !searching)
                        SliverToBoxAdapter(
                          child: _carousel(context, box, voices, at),
                        ),
                      if (voices.isNotEmpty && !searching)
                        SliverToBoxAdapter(
                          child: _Inset(
                            child: _Choice(
                              voice: voices[at],
                              selectedId: selectedId,
                              picked: _recording[at],
                              onPicked: (i) =>
                                  setState(() => _recording[at] = i),
                              onChosen: _choose,
                              onDownload: downloads == null
                                  ? null
                                  : (reciter) => _open(
                                      ReciterDownloadsPage(
                                        reciter: reciter,
                                        look: voices[at].look,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        // Kept as the cards above it come and go, and the keyboard with it.
                        key: const ValueKey('search'),
                        child: _Inset(
                          child: Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.lg),
                            child: _searchField(context),
                          ),
                        ),
                      ),
                      if (searching && found.isEmpty)
                        SliverToBoxAdapter(
                          child: _Inset(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xl,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  l10n.quranReciterSearchNone,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.of(context).meta,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (searching) ...[
                        const SliverPadding(
                          padding: EdgeInsets.only(top: AppSpacing.lg),
                        ),
                        rows(found),
                      ] else ...[
                        if (known > 0 && known < voices.length) ...[
                          SliverToBoxAdapter(
                            child: _Heading(l10n.quranRecitersKnown),
                          ),
                          rows([for (var i = 0; i < known; i++) i]),
                        ],
                        SliverToBoxAdapter(
                          child: _Heading(l10n.quranRecitersAll),
                        ),
                        rows([
                          for (
                            var i = known < voices.length ? known : 0;
                            i < voices.length;
                            i++
                          )
                            i,
                        ]),
                        if (selectedId != null)
                          SliverToBoxAdapter(
                            child: Center(
                              child: TextButton(
                                onPressed: () => _choose(null),
                                child: Text(l10n.quranReciterNone),
                              ),
                            ),
                          ),
                      ],
                      SliverPadding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.lg,
                        ).withBottomInset(context),
                      ),
                    ],
                  );
                },
              ),
            },
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: GlassTopBar(
                title: widget.riwaya == QuranRiwaya.hafs
                    ? l10n.quranReciters
                    : l10n.quranRecitersOf(riwayaName(l10n, widget.riwaya)),
                color: glow,
                action: downloads == null
                    ? null
                    : (
                        icon: Icons.download_rounded,
                        label: l10n.quranDownloads,
                        onPressed: () => _open(const DownloadsPage()),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carousel(
    BuildContext context,
    BoxConstraints box,
    List<ReciterVoice> voices,
    int at,
  ) => SizedBox(
    // As tall as the card is at its full width, on a screen with room for it.
    height: math.min(
      (box.maxHeight * 0.5).clamp(260, 460),
      box.maxWidth * 0.72 / ReciterCard.aspectRatio + 10,
    ),
    child: CardCarousel(
      key: ValueKey(_jumps),
      count: voices.length,
      initial: at,
      aspectRatio: (_) => ReciterCard.aspectRatio,
      label: _spoken(context, voices[at]),
      onChanged: (place) {
        const SystemHaptics().selection();
        setState(() => _at = place);
      },
      itemBuilder: (context, place) {
        final voice = voices[place];
        final (first, second) = reciterNames(context, voice.name);
        return ReciterCard(
          name: voice.name,
          first: first,
          second: second,
          look: voice.look,
        );
      },
    ),
  );

  Widget _searchField(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      controller: _search,
      focusNode: _searchFocus,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: context.l10n.quranReciterSearch,
        prefixIcon: const AppIcon(Icons.search),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.searchClear,
                icon: const AppIcon(Icons.close),
                onPressed: () => setState(_search.clear),
              ),
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        enabledBorder: border(scheme.outline),
        focusedBorder: border(scheme.primary),
      ),
    );
  }

  static String _spoken(BuildContext context, ReciterVoice voice) {
    final (first, second) = reciterNames(context, voice.name);
    return second == null ? first : '$first, $second';
  }
}

/// Under the cards: how the reciter in the middle recites, and the button that chooses them.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.voice,
    required this.selectedId,
    required this.picked,
    required this.onPicked,
    required this.onChosen,
    required this.onDownload,
  });

  final ReciterVoice voice;
  final int? selectedId;
  final int? picked;
  final ValueChanged<int> onPicked;
  final ValueChanged<Reciter> onChosen;

  /// Null where recitations cannot be downloaded.
  final ValueChanged<Reciter>? onDownload;

  /// How it is recited; and how much of the mushaf it is, when that is not nearly all.
  static String _way(BuildContext context, Reciter recording) {
    final way = recitationStyle(context, recording.style ?? 'murattal');
    final suras =
        RecitationSizes.suras - SuraRecitations.missing(recording.id).length;
    return suras > _nearlyAll ? way : '$way · ${suraCount(context, suras)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final recordings = voice.recordings;
    final used = recordings.indexWhere((r) => r.id == selectedId);
    final at = picked ?? (used < 0 ? 0 : used);
    final reciter = recordings[at];
    final current = reciter.id == selectedId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Always there, so the button stays where it is from one card to the next.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            for (final (i, recording) in recordings.indexed)
              _Way(
                // The source names no way for a plain recording.
                name: _way(context, recording),
                selected: i == at,
                color: voice.look.light,
                onTap: recordings.length > 1 ? () => onPicked(i) : null,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              if (!current)
                BoxShadow(
                  color: voice.look.deep.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: const StadiumBorder(),
              backgroundColor: current
                  ? scheme.surfaceContainerLowest
                  : Color.lerp(voice.look.light, voice.look.deep, 0.35),
              foregroundColor: current
                  ? scheme.onSurface
                  : const Color(0xFFFFFBF2),
            ),
            onPressed: current
                ? () => Navigator.of(context).pop()
                : () => onChosen(reciter),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (current) ...[
                  const AppIcon(Icons.check, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    current
                        ? l10n.quranReciterCurrent
                        : l10n.quranReciterChoose,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: AppTextSize.body,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onDownload case final onDownload?) ...[
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
              onPressed: () => onDownload(reciter),
              icon: const AppIcon(Icons.download_rounded, size: 20),
              label: Text(l10n.quranDownloadReciter),
            ),
          ),
        ],
      ],
    );
  }
}

/// One way of reciting: murattal, mujawwad or for teaching.
class _Way extends StatelessWidget {
  const _Way({
    required this.name,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final Color color;

  /// Null when it is the only one.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      selected: onTap == null ? null : selected,
      inMutuallyExclusiveGroup: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                const SystemHaptics().selection();
                onTap!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: context.motion(AppMotion.medium),
              curve: AppMotion.standard,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                color: selected
                    ? scheme.surfaceContainerLowest
                    : scheme.surfaceContainerLowest.withValues(alpha: 0.4),
                border: Border.all(
                  color: selected ? color : scheme.outlineVariant,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Text(
                name,
                style: TextStyle(
                  fontFamily: AppFonts.ui,
                  fontSize: AppTextSize.meta,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// With more suras than this, what is missing is said only where it is downloaded.
const _nearlyAll = 107;

class _Inset extends StatelessWidget {
  const _Inset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ContentWidth(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: child,
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => _Inset(
    child: Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: AppTextSize.title,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    ),
  );
}

/// Some of the reciters, side by side; a tap brings one's card to the middle. Built only as it is
/// scrolled to: there are over 200.
class ReciterRow extends StatelessWidget {
  const ReciterRow({super.key, required this.across, required this.voices});

  /// How many a full row has.
  final int across;
  final List<({ReciterVoice voice, bool current, VoidCallback onTap})> voices;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      0,
      AppSpacing.lg,
      AppSpacing.lg,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < across; i++)
          Expanded(
            child: i < voices.length
                ? _Portrait(
                    voice: voices[i].voice,
                    current: voices[i].current,
                    onTap: voices[i].onTap,
                  )
                : const SizedBox.shrink(),
          ),
      ],
    ),
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.voice,
    required this.current,
    required this.onTap,
  });

  final ReciterVoice voice;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (first, second) = reciterNames(context, voice.name);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: current,
        child: PressableScale(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 2.5,
                        color: current ? voice.look.light : Colors.transparent,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: ReciterRosette(
                        name: voice.name,
                        look: voice.look,
                        size: 84,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    first,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: AppTextSize.meta,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (second != null)
                    Text(
                      second,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: 12,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (voice.suras <= _nearlyAll)
                    Text(
                      suraCount(context, voice.suras),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
