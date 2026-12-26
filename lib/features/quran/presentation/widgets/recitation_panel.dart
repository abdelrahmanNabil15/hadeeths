import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_audio_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/recitation_bar.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Opens everything about the recitation that [cubit] plays: the verse and its reciter, how far it
/// is, its speed, how many times each verse is heard, and the sleep timer.
Future<void> showRecitationPanel(
  BuildContext context,
  QuranAudioCubit cubit, {
  required VoidCallback onChooseReciter,
}) => showModalBottomSheet<void>(
  context: context,
  // Over the navigation bar, which floats above the sections.
  useRootNavigator: true,
  isScrollControlled: true,
  // Large text makes it as tall as the screen: it stays under the status bar.
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  showDragHandle: false,
  builder: (_) => BlocProvider.value(
    value: cubit,
    child: _RecitationPanel(onChooseReciter: onChooseReciter),
  ),
);

class _RecitationPanel extends StatelessWidget {
  const _RecitationPanel({required this.onChooseReciter});

  final VoidCallback onChooseReciter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final type = AppTypography.of(context);
    final cubit = context.read<QuranAudioCubit>();
    final reciter =
        SuraRecitations.of(cubit.reciterId ?? 0)?.latin ??
        context.select((SettingsCubit c) => c.state.quranReciterName);
    final quiet = SkyGlass.ink.withValues(alpha: 0.82);

    Widget choice(String title, Widget segments, {String? note}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        Text.rich(
          TextSpan(
            text: title,
            children: [
              if (note != null)
                TextSpan(
                  text: ' · $note',
                  style: TextStyle(color: quiet, fontWeight: FontWeight.w400),
                ),
            ],
          ),
          style: type.label.copyWith(color: SkyGlass.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        segments,
      ],
    );

    return BlocConsumer<QuranAudioCubit, QuranAudioState>(
      // Nothing left to control once it stops.
      listenWhen: (before, now) =>
          before.verse != null &&
          now.verse == null &&
          (ModalRoute.of(context)?.isCurrent ?? false),
      listener: (context, _) => Navigator.of(context).pop(),
      builder: (context, state) {
        final verse = state.verse;
        if (verse == null) return const SizedBox.shrink();
        final sleepAt = state.sleepAt;
        return SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.md),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: GlassPanel(
                radius: 32,
                padding: EdgeInsets.zero,
                child: Material(
                  type: MaterialType.transparency,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: SkyGlass.ink.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          header: true,
                          child: Text(
                            recitedVerseLabel(context, verse),
                            textAlign: TextAlign.center,
                            style: type.editorial.copyWith(color: SkyGlass.ink),
                          ),
                        ),
                        Center(
                          child: Tooltip(
                            message: l10n.quranAudioChangeReciter,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: quiet,
                              ),
                              iconAlignment: IconAlignment.end,
                              icon: const AppIcon(
                                Icons.keyboard_arrow_down_rounded,
                              ),
                              label: Text(
                                reciter == null
                                    ? l10n.quranChooseReciter
                                    : reciterNames(context, reciter).$1,
                                textAlign: TextAlign.center,
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                onChooseReciter();
                              },
                            ),
                          ),
                        ),
                        if (state.failure case final failure?) ...[
                          Text(
                            failure.kind == FailureKind.notFound
                                ? l10n.quranReciterNoRecording
                                : failureMessage(l10n, failure),
                            textAlign: TextAlign.center,
                            style: type.meta.copyWith(color: SkyGlass.ink),
                          ),
                          Center(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: SkyGlass.ink,
                              ),
                              onPressed: cubit.retry,
                              child: Text(l10n.retry),
                            ),
                          ),
                        ] else ...[
                          _Progress(state: state, onSeek: cubit.seek),
                          _Transport(state: state, cubit: cubit),
                        ],
                        choice(
                          l10n.quranAudioSpeed,
                          GlassSegments<double>(
                            options: [
                              for (final speed in const [0.75, 1.0, 1.25, 1.5])
                                (
                                  speed,
                                  digits.localize(
                                    '${speed == 1 ? '1' : speed}×',
                                  ),
                                  '',
                                ),
                            ],
                            selected: state.speed,
                            onSelected: cubit.setSpeed,
                          ),
                        ),
                        choice(
                          l10n.quranAudioRepeat,
                          GlassSegments<int>(
                            options: [
                              (1, l10n.quranAudioRepeatOnce, ''),
                              for (final times in const [3, 5])
                                (times, digits.localize('$times×'), ''),
                              (QuranAudioState.endless, '∞', ''),
                            ],
                            selected: state.repeat,
                            onSelected: cubit.setRepeat,
                          ),
                        ),
                        choice(
                          l10n.quranAudioSleep,
                          note: sleepAt == null
                              ? null
                              : l10n.quranAudioSleepAt(
                                  formatClock(
                                    sleepAt,
                                    arabic:
                                        Localizations.localeOf(
                                          context,
                                        ).languageCode ==
                                        'ar',
                                    use24Hour:
                                        MediaQuery.alwaysUse24HourFormatOf(
                                          context,
                                        ),
                                    digits: digits,
                                  ),
                                ),
                          GlassSegments<int>(
                            options: [
                              (0, l10n.quranAudioSleepOff, ''),
                              for (final minutes in const [15, 30, 60])
                                (
                                  minutes,
                                  l10n.quranAudioSleepMinutes(
                                    digits.format(minutes),
                                  ),
                                  '',
                                ),
                            ],
                            selected: state.sleepMinutes ?? 0,
                            onSelected: (minutes) =>
                                cubit.sleepAfter(minutes == 0 ? null : minutes),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _clock(Digits digits, Duration d) {
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return digits.localize('${d.inMinutes}:$seconds');
}

/// How far the verse is, and the way to move in it. Runs left to right in both languages, as
/// players do.
class _Progress extends StatefulWidget {
  const _Progress({required this.state, required this.onSeek});

  final QuranAudioState state;
  final ValueChanged<Duration> onSeek;

  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
  /// How far along the finger is, from 0 to 1, while it moves the thumb.
  double? _held;

  @override
  Widget build(BuildContext context) {
    final digits = context.digits;
    final total = widget.state.duration ?? Duration.zero;
    final known = total > Duration.zero;
    final at =
        _held ??
        (known
            ? (widget.state.position.inMilliseconds / total.inMilliseconds)
                  .clamp(0.0, 1.0)
            : 0.0);
    final style = AppTypography.of(
      context,
    ).meta.copyWith(color: SkyGlass.ink.withValues(alpha: 0.82));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          Text(_clock(digits, total * at), style: style),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                activeTrackColor: SkyGlass.ink,
                inactiveTrackColor: SkyGlass.ink.withValues(alpha: 0.28),
                disabledInactiveTrackColor: SkyGlass.ink.withValues(
                  alpha: 0.28,
                ),
                thumbColor: SkyGlass.ink,
                overlayColor: SkyGlass.ink.withValues(alpha: 0.12),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              ),
              child: Slider(
                value: at,
                semanticFormatterCallback: (to) => _clock(digits, total * to),
                onChanged: known ? (to) => setState(() => _held = to) : null,
                onChangeEnd: (to) {
                  setState(() => _held = null);
                  widget.onSeek(total * to);
                },
              ),
            ),
          ),
          Text(_clock(digits, total), style: style),
        ],
      ),
    );
  }
}

/// Previous, play or pause, next. Left to right in both languages, as the arrows point.
class _Transport extends StatelessWidget {
  const _Transport({required this.state, required this.cubit});

  final QuranAudioState state;
  final QuranAudioCubit cubit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget step(String label, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: label,
          iconSize: 32,
          color: SkyGlass.ink,
          disabledColor: SkyGlass.ink.withValues(alpha: 0.35),
          icon: AppIcon(icon),
          onPressed: onPressed,
        );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.lg,
        children: [
          step(
            l10n.quranAudioPrevious,
            Icons.skip_previous,
            cubit.hasPrevious ? cubit.previous : null,
          ),
          RecitationPlayButton(
            state: state,
            cubit: cubit,
            color: SkyGlass.ink,
            onColor: SkyGlass.onInk,
            size: 68,
          ),
          step(
            l10n.quranAudioNext,
            Icons.skip_next,
            cubit.hasNext ? cubit.next : null,
          ),
        ],
      ),
    );
  }
}
