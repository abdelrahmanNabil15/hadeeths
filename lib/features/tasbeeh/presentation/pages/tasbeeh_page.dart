import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/tasbeeh/domain/subha_dhikr.dart';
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
        child: BlocBuilder<TasbeehCubit, TasbeehState>(
          builder: (context, state) => Scaffold(
            // The colour runs up behind the title, so the whole screen is one surface.
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              title: Text(context.l10n.tasbeehTitle),
              actions: [
                if (state.loaded) _TargetMenu(target: state.counter.target),
              ],
            ),
            body: state.loaded ? _Counter(state: state) : const LoadingView(),
          ),
        ),
      ),
    );
  }
}

/// The target, chosen from the bar so the screen stays one place to tap.
class _TargetMenu extends StatelessWidget {
  const _TargetMenu({required this.target});

  final int? target;

  /// Stands for "no target" in the menu (a menu cannot return null).
  static const _none = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cubit = context.read<TasbeehCubit>();
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: PopupMenuButton<int>(
        tooltip: l10n.tasbeehTargetHeading,
        icon: const AppIcon(Icons.flag_outlined),
        onSelected: (value) => cubit.setTarget(value == _none ? null : value),
        itemBuilder: (context) => [
          for (final (value, label) in [
            (_none, l10n.tasbeehNoTarget),
            for (final t in TasbeehCounter.targets) (t, digits.format(t)),
          ])
            CheckedPopupMenuItem<int>(
              value: value,
              checked: (target ?? _none) == value,
              child: Text(label),
            ),
        ],
      ),
    );
  }
}

/// The whole screen is the counter: a tap anywhere counts, the number sits in the middle, and a
/// soft colour rises from the bottom as the round fills (gold once the target is reached). Only
/// undo and reset take taps for themselves.
class _Counter extends StatefulWidget {
  const _Counter({required this.state});

  final TasbeehState state;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  /// The bead ring never grows past this, so on a tablet it stays a misbaha, not a hoop.
  static const double _ringMax = 340;

  /// Where the last finger came down, so the ripple starts under it.
  Offset? _touch;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final type = AppTypography.of(context);
    final cubit = context.read<TasbeehCubit>();
    final counter = state.counter;
    final target = counter.target;
    final count = digits.format(counter.count);
    final empty = counter.count == 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          button: true,
          label: l10n.tasbeehCountLabel(count),
          hint: l10n.tasbeehTapHint,
          liveRegion: true,
          excludeSemantics: true,
          onTap: cubit.tap,
          // The count goes up the moment a finger touches down, not when it lifts, so quick taps
          // are never merged or dropped.
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _touch = event.localPosition;
              cubit.tap();
            },
            child: _Backdrop(counter: counter),
          ),
        ),
        // A ring that spreads from the finger and fades: each count is felt where it was made.
        if (_touch != null)
          IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(counter.count),
              tween: Tween(begin: 0, end: 1),
              duration: context.motion(AppMotion.emphasis),
              curve: AppMotion.standard,
              builder: (context, t, _) => CustomPaint(
                painter: _RipplePainter(
                  center: _touch!,
                  t: t,
                  color: counter.onTarget
                      ? AppColors.of(context).gold
                      : scheme.primary,
                ),
              ),
            ),
          ),
        SafeArea(
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Taps on the number fall through to the screen below it.
                  Expanded(
                    flex: 3,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final ring = math.min(
                              math.min(box.maxWidth, box.maxHeight),
                              _ringMax,
                            );
                            return Center(
                              child: SizedBox.square(
                                dimension: ring,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (target != null)
                                      Positioned.fill(
                                        child: _BeadRing(counter: counter),
                                      ),
                                    Padding(
                                      padding: EdgeInsets.all(ring * 0.17),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TweenAnimationBuilder<double>(
                                              // A small bump on every count; none with "remove animations".
                                              key: ValueKey(counter.count),
                                              tween: Tween(begin: 1.06, end: 1),
                                              duration: context.motion(
                                                AppMotion.short,
                                              ),
                                              curve: AppMotion.standard,
                                              builder:
                                                  (context, scale, child) =>
                                                      Transform.scale(
                                                        scale: scale,
                                                        child: child,
                                                      ),
                                              child: Text(
                                                count,
                                                style: type.number.copyWith(
                                                  fontSize:
                                                      AppTextSize.counter * 1.9,
                                                  fontWeight: FontWeight.w800,
                                                  height: 1.1,
                                                  color: scheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            if (target != null)
                                              Text(
                                                l10n.tasbeehOfTarget(
                                                  digits.format(target),
                                                ),
                                                style: TextStyle(
                                                  fontSize: AppTextSize.body,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // On a short screen with large text the words shrink to fit rather than push
                  // the buttons off the screen.
                  Flexible(
                    flex: 2,
                    child: IgnorePointer(
                      child: LayoutBuilder(
                        builder: (context, box) => FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: box.maxWidth,
                            child: _DhikrLine(
                              dhikr: SubhaDhikr.next(
                                count: counter.count,
                                target: target,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        tooltip: l10n.tasbeehUndo,
                        onPressed: empty ? null : cubit.undo,
                        icon: const AppIcon(Icons.undo_rounded),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      IconButton.filledTonal(
                        tooltip: l10n.tasbeehReset,
                        onPressed: empty
                            ? null
                            : () => _confirmReset(context, cubit),
                        icon: const AppIcon(Icons.restart_alt_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  IgnorePointer(
                    child: Center(
                      child: empty
                          ? Text(
                              l10n.tasbeehHint,
                              textAlign: TextAlign.center,
                              style: type.meta,
                            )
                          : target != null
                          ? _RoundPill(counter: counter)
                          : const SizedBox.shrink(),
                    ),
                  ),
                  if (state.saveFailed) ...[
                    const SizedBox(height: AppSpacing.md),
                    StatusBanner(
                      message: l10n.tasbeehSaveFailed,
                      kind: StatusKind.warning,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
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

/// The screen's colour: a gold glow in the top corner, and emerald rising from the bottom with the
/// round (a quiet wash with no target), turning gold the moment the target is reached.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.counter});

  final TasbeehCounter counter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final level = counter.target == null
        ? 0.35
        : 0.12 + 0.88 * counter.progress;
    final tint = counter.onTarget ? colors.gold : scheme.primary;
    return ColoredBox(
      color: scheme.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: AlignmentDirectional.topEnd.resolve(
                  Directionality.of(context),
                ),
                radius: 0.9,
                colors: [
                  colors.goldSoft.withValues(alpha: 0.45),
                  colors.goldSoft.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: level),
            duration: context.motion(AppMotion.emphasis),
            curve: AppMotion.standard,
            builder: (context, level, _) => TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: tint),
              duration: context.motion(AppMotion.medium),
              builder: (context, tint, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    stops: [0, level * 0.55, level],
                    colors: [
                      tint!.withValues(alpha: 0.42),
                      tint.withValues(alpha: 0.22),
                      tint.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Rounds completed: 2", or "Target reached" with a tick the moment the count lands on it.
class _RoundPill extends StatelessWidget {
  const _RoundPill({required this.counter});

  final TasbeehCounter counter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final reached = counter.onTarget;
    final foreground = reached ? scheme.onSecondaryContainer : scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: reached
            ? scheme.secondaryContainer
            : scheme.surfaceContainerLowest.withValues(alpha: 0.85),
        border: Border.all(
          color: reached ? scheme.secondary : scheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reached) ...[
            AppIcon(
              Icons.check_circle,
              size: AppSizes.iconSmall,
              color: foreground,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(
              reached
                  ? l10n.tasbeehTargetReached
                  : l10n.tasbeehRounds(context.digits.format(counter.rounds)),
              style: TextStyle(
                fontSize: AppTextSize.meta + 1,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter({
    required this.center,
    required this.t,
    required this.color,
  });

  final Offset center;

  /// 0 as the finger lands, 1 when the ring has faded away.
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final fade = 1 - t;
    canvas
      ..drawCircle(
        center,
        28 + 140 * t,
        Paint()..color = color.withValues(alpha: 0.10 * fade),
      )
      ..drawCircle(
        center,
        28 + 140 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.35 * fade),
      );
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.t != t || old.center != center || old.color != color;
}

/// A misbaha around the number: 33 beads, filled as the round goes on (each bead a third of the
/// round for 99 and 100), all gold once the target is reached.
class _BeadRing extends StatelessWidget {
  const _BeadRing({required this.counter});

  final TasbeehCounter counter;

  static const beads = 33;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final filled = counter.onTarget
        ? beads
        : (counter.progress * beads).floor().clamp(0, beads);
    return CustomPaint(
      painter: _BeadPainter(
        filled: filled,
        bead: counter.onTarget ? colors.gold : scheme.primary,
        empty: scheme.onSurface.withValues(alpha: 0.12),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  const _BeadPainter({
    required this.filled,
    required this.bead,
    required this.empty,
  });

  final int filled;
  final Color bead;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    const count = _BeadRing.beads;
    final radius = size.shortestSide / 2;
    final dot = radius * 0.05;
    final center = size.center(Offset.zero);
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      // From the top, clockwise.
      final angle = -math.pi / 2 + 2 * math.pi * i / count;
      final at =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius - dot);
      final on = i < filled;
      canvas.drawCircle(
        at,
        // The newest bead is a little larger, where the thumb has reached.
        on && i == filled - 1 ? dot * 1.3 : dot,
        paint..color = on ? bead : empty,
      );
    }
  }

  @override
  bool shouldRepaint(_BeadPainter old) =>
      old.filled != filled || old.bead != bead || old.empty != empty;
}

/// What to say with the next bead, with its source; in English its meaning too. It changes every 33
/// (and to the tahleel for the hundredth), fading from one to the next.
class _DhikrLine extends StatelessWidget {
  const _DhikrLine({required this.dhikr});

  final SubhaDhikr dhikr;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = AppTypography.of(context);
    final scheme = Theme.of(context).colorScheme;
    final arabicUi = Localizations.localeOf(context).languageCode == 'ar';
    final long = dhikr == SubhaDhikr.tahleel;
    return AnimatedSwitcher(
      duration: context.motion(AppMotion.medium),
      child: Column(
        key: ValueKey(dhikr),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dhikr.arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: type.editorial.copyWith(
              fontSize: long ? AppTextSize.heading : AppTextSize.title + 4,
              color: scheme.onSurface,
            ),
          ),
          if (!arabicUi)
            Text(dhikr.english, textAlign: TextAlign.center, style: type.meta),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.tasbeehDhikrSource(
              context.digits.format(SubhaDhikr.muslimNumber),
            ),
            textAlign: TextAlign.center,
            style: type.label.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
