import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/petal_medallion.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/notification_explain.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The counter once a number has been entered: a flower with a petal for every day, sewn as the
/// days are made up.
class QadaPlanView extends StatelessWidget {
  const QadaPlanView({super.key, required this.state, required this.snapshot});

  final QadaState state;
  final QadaSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<QadaCubit>();
    final days = state.daysToRamadan;
    final progress = premiumLocalized(
      digits,
      l10n.qadaProgress(snapshot.done, snapshot.total),
    );
    return TentScaffold(
      title: l10n.qadaTitle,
      tent: RamadanTent(
        ornament: TentOrnament.leaves,
        centre: 138,
        below: 180,
        childSize: 224,
        child: _Flower(snapshot: snapshot, progress: progress),
      ),
      children: [
        TentPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TentTitle(l10n.qadaTitle),
              ExcludeSemantics(
                child: Text(
                  progress,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTextSize.heading,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (snapshot.finished)
                PremiumNote(message: l10n.qadaFinished, strong: true)
              else
                PremiumBigButton(
                  label: state.doneToday
                      ? l10n.qadaMarkedToday
                      : l10n.qadaMarkToday,
                  icon: state.doneToday ? Icons.check_rounded : null,
                  onTap: state.doneToday ? null : cubit.markToday,
                ),
              if (snapshot.recent.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                      minimumSize: const Size.square(AppSizes.minTouchTarget),
                    ),
                    onPressed: cubit.undo,
                    icon: const AppIcon(Icons.undo_rounded, size: 18),
                    label: Text(
                      l10n.qadaUndo,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              if (days != null && snapshot.owed > 0)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: PremiumNote(
                    message: premiumLocalized(digits, l10n.qadaAdvice(days)),
                  ),
                ),
              const ClothSeam(space: AppSpacing.xxl),
            ],
          ),
        ),
        _Settings(snapshot: snapshot, state: state),
        if (snapshot.recent.isNotEmpty) _Recent(days: snapshot.recent),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

/// The days still owed, in the flower's centre.
class _Flower extends StatelessWidget {
  const _Flower({required this.snapshot, required this.progress});

  final QadaSnapshot snapshot;
  final String progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cloth = ClothColors.of(context);
    final owed = premiumLocalized(digits, l10n.qadaDaysCount(snapshot.owed));
    final words = TextStyle(
      fontSize: AppTextSize.meta,
      height: 1.35,
      fontWeight: FontWeight.w700,
      color: cloth.ink,
    );
    return Semantics(
      container: true,
      label: '${l10n.qadaOwedLabel} $owed. $progress',
      excludeSemantics: true,
      child: PetalMedallion(
        size: 224,
        petals: snapshot.total,
        sewn: snapshot.done,
        child: snapshot.finished
            ? const ClothStar(size: 64)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.qadaOwedLabel, style: words),
                  Text(
                    premiumNumber(digits, snapshot.owed),
                    // Already the largest thing on the screen.
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 52,
                      height: 0.95,
                      leadingDistribution: TextLeadingDistribution.even,
                      fontWeight: FontWeight.w700,
                      color: cloth.ink,
                    ),
                  ),
                  Text(premiumUnit(l10n, snapshot.owed), style: words),
                ],
              ),
      ),
    );
  }
}

/// "Days you owed" with plus and minus, and under it the optional weekly reminder, on the page.
class _Settings extends StatelessWidget {
  const _Settings({required this.snapshot, required this.state});

  final QadaSnapshot snapshot;
  final QadaState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cubit = context.read<QadaCubit>();
    final total = snapshot.total;
    final floor = snapshot.done;
    return TentPage(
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
            const ClothSeam(space: AppSpacing.xxl),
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
          style: TextStyle(
            fontFamily: AppFonts.editorial,
            fontSize: AppTextSize.title,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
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
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: AppSizes.minTouchTarget,
            child: CustomPaint(
              painter: SewnEdgePainter(
                color: onTap == null ? scheme.outlineVariant : scheme.outline,
                inset: 2,
                radius: AppSizes.minTouchTarget / 2,
              ),
              child: AppIcon(
                icon,
                size: AppSizes.icon,
                color: onTap == null
                    ? scheme.onSurface.withValues(alpha: 0.35)
                    : scheme.onSurface,
              ),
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
class _Recent extends StatelessWidget {
  const _Recent({required this.days});

  final List<DayKey> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    return TentPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ClothSeam(space: AppSpacing.xxl),
          Text(
            l10n.qadaRecentTitle,
            style: TextStyle(
              fontFamily: AppFonts.editorial,
              fontSize: AppTextSize.title,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          for (final day in days)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  const ClothStar(size: 26),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      weekdayName(l10n, day.weekday),
                      style: const TextStyle(
                        fontSize: AppTextSize.body,
                        fontWeight: FontWeight.w700,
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
