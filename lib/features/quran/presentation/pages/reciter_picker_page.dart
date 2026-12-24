import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/state/load_status.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/glass_capsule.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_content_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/reciter_art.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// One reciter, with every way of reciting the source has from them.
class _Voice {
  _Voice(this.look);

  final ReciterLook look;
  final recordings = <Reciter>[];

  String get name => recordings.first.name;

  static List<_Voice> of(List<Reciter> reciters) {
    final voices = <String, _Voice>{};
    for (final reciter in reciters) {
      voices
          .putIfAbsent(
            ReciterNames.latin(reciter.name),
            () => _Voice(ReciterLook.at(voices.length)),
          )
          .recordings
          .add(reciter);
    }
    return voices.values.toList();
  }
}

/// Every reciter the API has (owner's decision, 2026-10-17: none excluded), each a card of their
/// own to swipe through, by the name they are known by in Arabic and in English. The page takes a
/// breath of the colour of the card in the middle. Below, all of them at once.
class ReciterPickerPage extends StatefulWidget {
  const ReciterPickerPage({super.key});

  @override
  State<ReciterPickerPage> createState() => _ReciterPickerPageState();
}

class _ReciterPickerPageState extends State<ReciterPickerPage> {
  final _scroll = ScrollController();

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
    super.dispose();
  }

  void _choose(Reciter? reciter) {
    context.read<SettingsCubit>().setQuranReciter(
      reciter?.id,
      name: reciter?.name,
    );
    Navigator.of(context).pop();
  }

  void _bring(int place) {
    const SystemHaptics().selection();
    setState(() {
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
    final state = context.watch<QuranContentCubit>().state;
    final selectedId = context.watch<SettingsCubit>().state.quranReciterId;
    final top = MediaQuery.paddingOf(context).top + _TopBar.height;

    final voices = _Voice.of(state.reciters);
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
                builder: (context, box) => ListView(
                  controller: _scroll,
                  padding: EdgeInsets.only(
                    top: top,
                    bottom: AppSpacing.lg,
                  ).withBottomInset(context),
                  children: [
                    if (voices.isNotEmpty) ...[
                      SizedBox(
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
                            final (first, second) = reciterNames(
                              context,
                              voice.name,
                            );
                            return ReciterCard(
                              name: voice.name,
                              first: first,
                              second: second,
                              look: voice.look,
                            );
                          },
                        ),
                      ),
                      ContentWidth(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          child: _Choice(
                            voice: voices[at],
                            selectedId: selectedId,
                            picked: _recording[at],
                            onPicked: (i) => setState(() => _recording[at] = i),
                            onChosen: _choose,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    ContentWidth(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.quranRecitersAll,
                                style: TextStyle(
                                  fontFamily: AppFonts.ui,
                                  fontSize: AppTextSize.title,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _Everyone(
                              voices: voices,
                              inUse: inUse,
                              onTap: _bring,
                            ),
                            if (selectedId != null)
                              Center(
                                child: TextButton(
                                  onPressed: () => _choose(null),
                                  child: Text(l10n.quranReciterNone),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            },
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _TopBar(title: l10n.quranReciters, color: glow),
            ),
          ],
        ),
      ),
    );
  }

  static String _spoken(BuildContext context, _Voice voice) {
    final (first, second) = reciterNames(context, voice.name);
    return second == null ? first : '$first, $second';
  }
}

/// The title and a glass button back, over the list, which fades out as it passes under them.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.color});

  final String title;

  /// What is behind it.
  final Color color;

  /// Below the status bar.
  static const height = AppSizes.minTouchTarget + AppSpacing.sm * 2;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color, color.withValues(alpha: 0)],
          stops: const [0, 0.88, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: AppSizes.minTouchTarget,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const GlassCapsule(),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        padding: EdgeInsets.zero,
                        icon: const AppIcon(Icons.arrow_back),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: AppTextSize.body,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.minTouchTarget),
              ],
            ),
          ),
        ),
      ),
    );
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
  });

  final _Voice voice;
  final int? selectedId;
  final int? picked;
  final ValueChanged<int> onPicked;
  final ValueChanged<Reciter> onChosen;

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
                name: recitationStyle(context, recording.style ?? 'murattal'),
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

/// All the reciters at once; a tap brings one's card to the middle.
class _Everyone extends StatelessWidget {
  const _Everyone({
    required this.voices,
    required this.inUse,
    required this.onTap,
  });

  final List<_Voice> voices;
  final int inUse;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final large = MediaQuery.textScalerOf(context).scale(10) > 13;
      final across = large ? 2 : (box.maxWidth / 116).floor().clamp(3, 5);
      final width = (box.maxWidth / across).floorToDouble();
      return Wrap(
        runSpacing: AppSpacing.lg,
        children: [
          for (final (place, voice) in voices.indexed)
            SizedBox(
              width: width,
              child: _Portrait(
                voice: voice,
                current: place == inUse,
                onTap: () => onTap(place),
              ),
            ),
        ],
      );
    },
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.voice,
    required this.current,
    required this.onTap,
  });

  final _Voice voice;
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
