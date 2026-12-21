import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/notification_explain.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The counter once a number has been entered.
class QadaPlanView extends StatelessWidget {
  const QadaPlanView({super.key, required this.state, required this.snapshot});

  final QadaState state;
  final QadaSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final cubit = context.read<QadaCubit>();
    final days = state.daysToRamadan;
    return PremiumCanvas(
      child: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ).withBottomInset(context),
          children: [
            _Hero(snapshot: snapshot),
            const SizedBox(height: AppSpacing.lg + 4),
            if (snapshot.finished)
              PremiumNote(
                icon: Icons.check_circle_outline,
                message: l10n.qadaFinished,
                tint: colors.success,
              )
            else if (state.doneToday)
              PremiumBigButton(
                label: l10n.qadaMarkedToday,
                icon: Icons.check_rounded,
                colors: [
                  scheme.surfaceContainerHigh,
                  scheme.surfaceContainerHighest,
                ],
                foreground: scheme.onSurface,
                glow: scheme.shadow,
              )
            else
              PremiumBigButton(
                label: l10n.qadaMarkToday,
                icon: Icons.check_rounded,
                colors: premiumGoldFace(colors),
                foreground: colors.hero,
                glow: colors.heroAccent,
                onTap: cubit.markToday,
              ),
            if (snapshot.recent.isNotEmpty)
              Align(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: cubit.undo,
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: Text(
                    l10n.qadaUndo,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            if (days != null && snapshot.owed > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              PremiumNote(
                icon: Icons.spa_outlined,
                message: premiumLocalized(
                  context.digits,
                  l10n.qadaAdvice(days),
                ),
                tint: colors.gold,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _SettingsCard(snapshot: snapshot, state: state),
            if (snapshot.recent.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _RecentCard(days: snapshot.recent),
            ],
          ],
        ),
      ),
    );
  }
}

/// The emerald card: the days still owed, a ring and one crescent per day (up to ten).
class _Hero extends StatelessWidget {
  const _Hero({required this.snapshot});

  final QadaSnapshot snapshot;

  static const _maxDots = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    final progress = snapshot.total == 0 ? 0.0 : snapshot.done / snapshot.total;
    final owedText = premiumLocalized(
      digits,
      l10n.qadaDaysCount(snapshot.owed),
    );
    final progressText = premiumLocalized(
      digits,
      l10n.qadaProgress(snapshot.done, snapshot.total),
    );
    final unit = premiumUnit(l10n, snapshot.owed);
    final radius = BorderRadius.circular(30);
    return Semantics(
      container: true,
      label: '${l10n.qadaOwedLabel} $owedText. $progressText',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(colors.hero, Colors.white, 0.07)!,
                colors.hero,
                Color.lerp(colors.hero, Colors.black, 0.28)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: colors.hero.withValues(alpha: 0.38),
                blurRadius: 30,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GeometricPattern(
                    color: colors.onHero.withValues(alpha: 0.07),
                    tileSize: 64,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _Headline(
                              snapshot: snapshot,
                              unit: unit,
                              progressText: progressText,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          SizedBox.square(
                            dimension: 112,
                            child: CustomPaint(
                              painter: _RingPainter(
                                progress: progress,
                                track: colors.onHero.withValues(alpha: 0.16),
                                dots: colors.onHero.withValues(alpha: 0.38),
                                from: Color.lerp(
                                  colors.heroAccent,
                                  Colors.white,
                                  0.3,
                                )!,
                                to: colors.heroAccent,
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        premiumNumber(digits, snapshot.owed),
                                        style: TextStyle(
                                          fontFamily: AppFonts.editorial,
                                          fontSize: 36,
                                          height: 1.1,
                                          fontWeight: FontWeight.w700,
                                          color: colors.onHero,
                                        ),
                                      ),
                                      Text(
                                        unit,
                                        style: TextStyle(
                                          fontSize: AppTextSize.meta,
                                          fontWeight: FontWeight.w800,
                                          color: colors.heroAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (snapshot.total <= _maxDots) ...[
                        const SizedBox(height: AppSpacing.xl),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            for (var i = 0; i < snapshot.total; i++)
                              _Crescent(done: i < snapshot.done),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "You still owe", the big number with its unit, and how many are made up.
class _Headline extends StatelessWidget {
  const _Headline({
    required this.snapshot,
    required this.unit,
    required this.progressText,
  });

  final QadaSnapshot snapshot;
  final String unit;
  final String progressText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.qadaOwedLabel,
          style: TextStyle(
            fontSize: AppTextSize.body,
            fontWeight: FontWeight.w600,
            color: colors.onHeroMuted,
          ),
        ),
        if (snapshot.finished)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.qadaFinished,
              style: TextStyle(
                fontFamily: AppFonts.editorial,
                fontSize: 30,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: colors.onHero,
              ),
            ),
          )
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  premiumNumber(digits, snapshot.owed),
                  style: TextStyle(
                    fontFamily: AppFonts.editorial,
                    fontSize: 76,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: colors.onHero,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  unit,
                  style: TextStyle(
                    fontFamily: AppFonts.editorial,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    color: colors.onHero,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          progressText,
          style: TextStyle(
            fontSize: AppTextSize.body,
            fontWeight: FontWeight.w700,
            color: colors.onHero,
          ),
        ),
      ],
    );
  }
}

/// One day: a gold disc with a crescent once made up, an empty ring until then.
class _Crescent extends StatelessWidget {
  const _Crescent({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(colors.heroAccent, Colors.white, 0.3)!,
                  colors.heroAccent,
                ],
              )
            : null,
        border: done
            ? null
            : Border.all(
                color: colors.onHeroMuted.withValues(alpha: 0.55),
                width: 1.5,
              ),
      ),
      child: done
          ? Icon(Icons.nightlight_round, size: 17, color: colors.hero)
          : null,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.dots,
    required this.from,
    required this.to,
  });

  final double progress;
  final Color track;
  final Color dots;
  final Color from;
  final Color to;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final c = size.center(Offset.zero);
    final radius = size.width / 2 - stroke / 2;
    final area = Rect.fromCircle(center: c, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(c, radius, base);
    // Twelve small marks on the track, like the hours of a dial.
    final mark = Paint()..color = dots;
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * radius,
        1.8,
        mark,
      );
    }
    if (progress > 0) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(-math.pi / 2);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawArc(
        area,
        0,
        math.pi * 2 * progress.clamp(0, 1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            endAngle: math.pi * 2,
            colors: [from, to],
          ).createShader(area),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.dots != dots ||
      old.from != from ||
      old.to != to;
}

/// "Days you owed" with plus and minus, and under it the optional weekly reminder, in one card.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.snapshot, required this.state});

  final QadaSnapshot snapshot;
  final QadaState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<QadaCubit>();
    final total = snapshot.total;
    final floor = snapshot.done;
    return PremiumSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg + 2,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _TitleAndHint(
                  title: l10n.qadaTotalTitle,
                  hint: l10n.qadaTotalHint,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _Round(
                icon: Icons.remove_rounded,
                label: l10n.qadaDecrease,
                onTap: total > floor && total > 1
                    ? () => cubit.setTotal(total - 1)
                    : null,
              ),
              SizedBox(
                width: 46,
                child: Text(
                  premiumNumber(digits, total),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppFonts.editorial,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Round(
                icon: Icons.add_rounded,
                label: l10n.qadaIncrease,
                onTap: total < QadaSnapshot.maxTotal
                    ? () => cubit.setTotal(total + 1)
                    : null,
              ),
            ],
          ),
          if (cubit.reminders != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Divider(height: 1, color: scheme.outlineVariant),
            ),
            _ReminderRow(state: state),
          ],
        ],
      ),
    );
  }
}

class _TitleAndHint extends StatelessWidget {
  const _TitleAndHint({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: AppTextSize.heading,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          hint,
          style: TextStyle(
            fontSize: AppTextSize.meta,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: scheme.surfaceContainerHigh,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 52,
            child: Icon(
              icon,
              size: 26,
              color: onTap == null
                  ? scheme.onSurface.withValues(alpha: 0.35)
                  : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// The optional weekly reminder: one switch, off until the user turns it on.
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.state});

  final QadaState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<QadaCubit>();
    final problem = state.reminderProblem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Row(
            children: [
              Expanded(
                child: _TitleAndHint(
                  title: l10n.qadaReminderSwitch,
                  hint: premiumLocalized(context.digits, l10n.qadaReminderHint),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              AppSwitch(
                value: state.reminderOn,
                onChanged: (on) => cubit.setReminder(
                  on,
                  explain: () => explainNotifications(context),
                ),
              ),
            ],
          ),
        ),
        if (problem == QadaReminderOutcome.needsSettings ||
            problem == QadaReminderOutcome.denied) ...[
          const SizedBox(height: AppSpacing.md),
          StatusBanner(
            message: l10n.remindersDenied,
            kind: StatusKind.warning,
            actionLabel: l10n.openSettings,
            onAction: cubit.openNotificationSettings,
          ),
        ] else if (problem == QadaReminderOutcome.unavailable) ...[
          const SizedBox(height: AppSpacing.md),
          StatusBanner(
            message: l10n.qadaReminderProblem,
            kind: StatusKind.warning,
          ),
        ],
      ],
    );
  }
}

/// The last few days a make-up fast was logged.
class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.days});

  final List<DayKey> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    return PremiumSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.qadaRecentTitle,
            style: const TextStyle(
              fontSize: AppTextSize.heading,
              fontWeight: FontWeight.w800,
            ),
          ),
          for (final day in days)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primaryContainer,
                    ),
                    child: Icon(
                      Icons.nightlight_round,
                      size: 19,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      weekdayName(l10n, day.weekday),
                      style: const TextStyle(
                        fontSize: AppTextSize.body + 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${digits.format(day.day)} '
                    '${gregorianMonthName(l10n, day.month)}',
                    style: TextStyle(
                      fontSize: AppTextSize.body,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
