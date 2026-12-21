import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/state/bag_cubit.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_art.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_habit_meta.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The bag once habits are chosen: how full it is, the week, and one tap per habit for today.
class BagDailyView extends StatelessWidget {
  const BagDailyView({super.key, required this.state});

  final BagState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final snapshot = state.snapshot!;
    final percent = (snapshot.progress * 100).floor();
    final days = state.daysToRamadan;
    return PremiumCanvas(
      child: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ).withBottomInset(context),
          children: [
            Center(child: BagArt(height: 190)),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              container: true,
              label: l10n.bagFilled(percent),
              child: ExcludeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      premiumLocalized(digits, l10n.bagFilled(percent)),
                      style: TextStyle(
                        fontFamily: AppFonts.editorial,
                        fontSize: 30,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (days != null && days > 0)
                      Text(
                        // Countdowns use Latin digits (the Arabic zero looks like a dot).
                        l10n.bagDaysToRamadan(days),
                        style: TextStyle(
                          fontSize: AppTextSize.meta,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ProgressDots(progress: snapshot.progress, colors: colors),
            const SizedBox(height: AppSpacing.lg),
            _StreakCard(snapshot: snapshot, colors: colors),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.bagToday,
                  style: const TextStyle(
                    fontSize: AppTextSize.heading,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Flexible(
                  child: Text(
                    l10n.bagOneTapEach,
                    style: TextStyle(
                      fontSize: AppTextSize.meta,
                      fontWeight: FontWeight.w700,
                      color: colors.gold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final habit in snapshot.enabled) ...[
              _HabitRow(habit: habit, snapshot: snapshot, colors: colors),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            PremiumNote(
              icon: Icons.eco_outlined,
              message: l10n.bagGentle,
              tint: colors.sage,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.progress, required this.colors});

  final double progress;
  final AppColors colors;

  static const _count = 20;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lit = (progress * _count).floor();
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < _count; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: i < lit ? colors.gold : scheme.surfaceContainerHighest,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.snapshot, required this.colors});

  final BagSnapshot snapshot;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    return PremiumSurface(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                premiumNumber(digits, snapshot.streak),
                style: TextStyle(
                  fontFamily: AppFonts.editorial,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  color: scheme.primary,
                ),
              ),
              Text(
                l10n.bagStreakLabel,
                style: TextStyle(
                  fontSize: AppTextSize.meta,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < snapshot.week.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _DayDot(
                      day: snapshot.week[i],
                      isToday: i == snapshot.week.length - 1,
                      colors: colors,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.day,
    required this.isToday,
    required this.colors,
  });

  final BagDay day;
  final bool isToday;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = weekdayName(l10n, day.day.weekday);
    return Semantics(
      label: name,
      checked: day.done,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: day.done ? scheme.primary : scheme.surfaceContainerHigh,
              border: isToday && !day.done
                  ? Border.all(color: colors.gold, width: 2.5)
                  : null,
            ),
            child: day.done
                ? Icon(Icons.check_rounded, size: 16, color: scheme.onPrimary)
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            _initial(name),
            style: TextStyle(
              fontSize: AppTextSize.meta,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.habit,
    required this.snapshot,
    required this.colors,
  });

  final BagHabit habit;
  final BagSnapshot snapshot;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final done = snapshot.doneToday.contains(habit);
    final byHand = habit.tickedByHand;
    final prayers = snapshot.prayersToday;
    final subtitle = byHand
        ? (done ? l10n.bagDone : l10n.bagTapWhenDone)
        : (done
              ? l10n.bagPrayersAll
              : premiumLocalized(digits, l10n.bagPrayersSoFar(prayers)));
    return Semantics(
      button: byHand,
      checked: done,
      label: '${habit.title(l10n)}. $subtitle',
      excludeSemantics: true,
      onTap: byHand ? () => context.read<BagCubit>().toggle(habit) : null,
      child: PremiumSurface(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            canRequestFocus: false,
            borderRadius: BorderRadius.circular(24),
            onTap: byHand ? () => context.read<BagCubit>().toggle(habit) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    _Trailing(
                      done: done,
                      byHand: byHand,
                      prayers: prayers,
                      colors: colors,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.title(l10n),
                            style: const TextStyle(
                              fontSize: AppTextSize.heading,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: AppTextSize.meta,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(habit.icon, color: scheme.primary, size: 26),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({
    required this.done,
    required this.byHand,
    required this.prayers,
    required this.colors,
  });

  final bool done;
  final bool byHand;
  final int prayers;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final digits = context.digits;
    const size = 56.0;
    if (done) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.primary,
        ),
        child: Icon(Icons.check_rounded, color: scheme.onPrimary, size: 32),
      );
    }
    if (!byHand) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.gold, width: 2.5),
        ),
        child: Text(
          premiumNumber(digits, prayers),
          style: TextStyle(
            fontFamily: AppFonts.editorial,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: colors.gold,
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.gold, width: 2),
      ),
      child: Icon(Icons.add_rounded, color: scheme.primary, size: 30),
    );
  }
}

/// One letter for a weekday: the first after the Arabic "ال" (which all start the same).
String _initial(String name) {
  final bare = name.startsWith('ال') && name.length > 2
      ? name.substring(2)
      : name;
  return bare.characters.first;
}
