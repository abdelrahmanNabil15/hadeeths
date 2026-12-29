import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_capsule.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_audio_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/recitation_panel.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// "Al-Baqarah · Verse 2".
String recitedVerseLabel(BuildContext context, VerseRef verse) =>
    '${suraName(context, verse.sura)} · '
    '${context.l10n.quranVerseLabel(context.digits.format(verse.verse))}';

/// The recitation while it plays: a glass capsule in the navigation bar's place, as iOS keeps what
/// is playing. A ring round the play button fills with the verse; a tap on the words opens
/// [showRecitationPanel]. Foreground playback only -- see `docs/QURAN_API_REFACTOR_PLAN.md`
/// flag D. Shows nothing until something has been played.
class RecitationBar extends StatelessWidget {
  const RecitationBar({super.key, required this.onChooseReciter});

  final VoidCallback onChooseReciter;

  /// Lower than the navigation bar: what it leaves goes to the page.
  static const height = 50.0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuranAudioCubit>().state;
    final verse = state.verse;
    if (state.status == AudioPlaybackStatus.idle || verse == null) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final cubit = context.read<QuranAudioCubit>();
    final scheme = Theme.of(context).colorScheme;
    final type = AppTypography.of(context);
    final failure = state.failure;
    final reciter =
        SuraRecitations.of(cubit.reciterId ?? 0)?.latin ??
        context.select((SettingsCubit c) => c.state.quranReciterName);
    final open = l10n.quranAudioOptions;
    void openPanel() =>
        showRecitationPanel(context, cubit, onChooseReciter: onChooseReciter);

    return TweenAnimationBuilder<double>(
      // Rises into place when the recitation starts.
      tween: Tween(begin: 1, end: 0),
      duration: context.motion(AppMotion.medium),
      curve: AppMotion.standard,
      builder: (context, low, child) =>
          FractionalTranslation(translation: Offset(0, low), child: child),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            const Positioned.fill(child: GlassCapsule()),
            Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    failure == null
                        ? RecitationPlayButton(
                            state: state,
                            cubit: cubit,
                            color: scheme.primary,
                            onColor: scheme.onPrimary,
                            size: 42,
                          )
                        : IconButton(
                            tooltip: l10n.retry,
                            icon: const AppIcon(Icons.refresh),
                            onPressed: cubit.retry,
                          ),
                    Expanded(
                      child: Semantics(
                        button: true,
                        hint: open,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                          onTap: openPanel,
                          child: SizedBox(
                            height: height,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: AppSpacing.sm,
                              ),
                              // Large text is made to fit; the panel has it whole.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: MediaQuery.textScalerOf(
                                      context,
                                    ).scale(240),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        recitedVerseLabel(context, verse),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: type.label.copyWith(
                                          color: scheme.onSurface,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (failure != null)
                                        Text(
                                          failure.kind == FailureKind.notFound
                                              ? l10n.quranReciterNoRecording
                                              : failureMessage(l10n, failure),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: type.meta.copyWith(
                                            color: scheme.error,
                                          ),
                                        )
                                      else if (reciter != null)
                                        Text(
                                          reciterNames(context, reciter).$1,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: type.meta.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (failure == null)
                      IconButton(
                        tooltip: l10n.quranAudioNext,
                        icon: const AppIcon(Icons.skip_next),
                        onPressed: cubit.hasNext ? cubit.next : null,
                      ),
                    IconButton(
                      tooltip: l10n.quranAudioStop,
                      icon: const AppIcon(Icons.close_rounded),
                      onPressed: cubit.stop,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Play or pause, in a ring that fills as the verse is read; the ring turns while it loads.
class RecitationPlayButton extends StatelessWidget {
  const RecitationPlayButton({
    super.key,
    required this.state,
    required this.cubit,
    required this.color,
    required this.onColor,
    this.size = 48,
  });

  final QuranAudioState state;
  final QuranAudioCubit cubit;
  final Color color;
  final Color onColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final playing = state.status == AudioPlaybackStatus.playing;
    final loading = state.status == AudioPlaybackStatus.loading;
    final total = state.duration?.inMilliseconds ?? 0;
    // Never smaller to touch than it should be, however small it looks.
    final touch = math.max(size, AppSizes.minTouchTarget);
    return SizedBox.square(
      dimension: touch,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: SizedBox.square(
              dimension: size - 3,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.18),
                value: loading
                    ? (context.reduceMotion ? 0 : null)
                    : total == 0
                    ? 0
                    : (state.position.inMilliseconds / total).clamp(0.0, 1.0),
              ),
            ),
          ),
          IconButton(
            tooltip: playing
                ? context.l10n.quranAudioPause
                : context.l10n.quranAudioPlay,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: touch, height: touch),
            icon: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: SizedBox.square(
                dimension: size - 12,
                child: AppIcon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: size * 0.46,
                  color: onColor,
                ),
              ),
            ),
            onPressed: switch (state.status) {
              AudioPlaybackStatus.playing => cubit.pause,
              AudioPlaybackStatus.paused => cubit.resume,
              _ => null,
            },
          ),
        ],
      ),
    );
  }
}
