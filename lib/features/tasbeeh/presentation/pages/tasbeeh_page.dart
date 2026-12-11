import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_counter.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tasbeeh/presentation/state/tasbeeh_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// A counter to tap, with an optional target. It carries no words of its own.
class TasbeehPage extends StatelessWidget {
  const TasbeehPage({
    super.key,
    required this.repository,
    this.haptics = const SystemHaptics(),
  });

  final TasbeehRepository repository;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          TasbeehCubit(repository: repository, haptics: haptics)..load(),
      // A round finished: the count reaches its target. Counted once a day.
      child: BlocListener<TasbeehCubit, TasbeehState>(
        listenWhen: (previous, current) =>
            previous.loaded &&
            current.loaded &&
            !previous.counter.onTarget &&
            current.counter.onTarget,
        listener: (context, state) =>
            ReviewScope.maybeOf(context)?.recordAction('tasbeeh:round'),
        child: Scaffold(
          appBar: AppBar(title: Text(context.l10n.tasbeehTitle)),
          body: ContentWidth(
            child: BlocBuilder<TasbeehCubit, TasbeehState>(
              builder: (context, state) =>
                  state.loaded ? _Counter(state: state) : const LoadingView(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.state});

  final TasbeehState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cubit = context.read<TasbeehCubit>();
    final counter = state.counter;
    final empty = counter.count == 0;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
      children: [
        _CounterCard(counter: counter, onTap: cubit.tap),
        const SizedBox(height: AppSpacing.md),
        // Both buttons as tall as the taller one when a long label wraps at large text.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: empty ? null : cubit.undo,
                  icon: const Icon(Icons.undo_rounded),
                  label: Text(l10n.tasbeehUndo),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: empty ? null : () => _confirmReset(context, cubit),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l10n.tasbeehReset),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SettingsSection(
          title: l10n.tasbeehTargetHeading,
          children: [
            SettingsChoiceChips<int?>(
              selected: counter.target,
              onSelected: cubit.setTarget,
              options: [
                (null, l10n.tasbeehNoTarget),
                for (final t in TasbeehCounter.targets) (t, digits.format(t)),
              ],
            ),
          ],
        ),
        if (state.saveFailed)
          StatusBanner(
            message: l10n.tasbeehSaveFailed,
            kind: StatusKind.warning,
          ),
      ],
    );
  }

  Future<void> _confirmReset(BuildContext context, TasbeehCubit cubit) async {
    final l10n = context.l10n;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.tasbeehResetTitle),
        content: Text(l10n.tasbeehResetBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.tasbeehReset),
          ),
        ],
      ),
    );
    if (agreed ?? false) await cubit.reset();
  }
}

/// The emerald card: the count in a gold ring, the round under it, and the whole card is the
/// button, so a thumb can count anywhere on it without looking.
class _CounterCard extends StatelessWidget {
  const _CounterCard({required this.counter, required this.onTap});

  final TasbeehCounter counter;
  final VoidCallback onTap;

  static const double _ring = 220;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final count = digits.format(counter.count);
    final target = counter.target;
    return Semantics(
      button: true,
      label: l10n.tasbeehCountLabel(count),
      hint: l10n.tasbeehTapHint,
      liveRegion: true,
      excludeSemantics: true,
      onTap: onTap,
      // The count goes up the moment a finger touches down, not when it lifts, so quick taps are
      // never merged or dropped.
      child: Listener(
        onPointerDown: (_) => onTap(),
        child: PressableScale(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: ColoredBox(
              color: colors.hero,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GeometricPattern(
                      color: colors.heroAccent.withValues(alpha: 0.08),
                      tileSize: 44,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (target != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: _RoundPill(counter: counter),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: SizedBox.square(
                            dimension: _ring,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: counter.progress),
                              duration: context.motion(AppMotion.short),
                              curve: AppMotion.standard,
                              builder: (context, progress, child) =>
                                  CustomPaint(
                                    painter: _RingPainter(
                                      progress: progress,
                                      track: colors.onHero.withValues(
                                        alpha: 0.14,
                                      ),
                                      fill: colors.heroAccent,
                                    ),
                                    child: child,
                                  ),
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.xl + AppSpacing.sm,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          count,
                                          style: type.number.copyWith(
                                            fontSize: AppTextSize.counter,
                                            fontWeight: FontWeight.w700,
                                            color: colors.onHero,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (target != null)
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          l10n.tasbeehOfTarget(
                                            digits.format(target),
                                          ),
                                          style: TextStyle(
                                            fontSize: AppTextSize.meta,
                                            height: 1.2,
                                            color: colors.onHeroMuted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.tasbeehHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: AppTextSize.meta,
                            height: AppLineHeight.body,
                            color: colors.onHeroMuted,
                          ),
                        ),
                      ],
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

/// "Rounds completed: 2", or a gold "Target reached" with a tick the moment the count lands on it.
class _RoundPill extends StatelessWidget {
  const _RoundPill({required this.counter});

  final TasbeehCounter counter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final reached = counter.onTarget;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: reached
            ? colors.heroAccent.withValues(alpha: 0.2)
            : colors.onHero.withValues(alpha: 0.1),
        border: Border.all(
          color: reached
              ? colors.heroAccent
              : colors.onHero.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reached) ...[
            Icon(
              Icons.check_circle,
              size: AppSizes.iconSmall,
              color: colors.heroAccent,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              reached
                  ? l10n.tasbeehTargetReached
                  : l10n.tasbeehRounds(context.digits.format(counter.rounds)),
              style: TextStyle(
                fontSize: AppTextSize.meta,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: reached ? colors.heroAccent : colors.onHero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin track with the round drawn over it in gold from the top, clockwise in either language
/// (the way a hand moves round a misbaha).
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  final double progress;
  final Color track;
  final Color fill;

  static const double _stroke = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0, 1),
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
