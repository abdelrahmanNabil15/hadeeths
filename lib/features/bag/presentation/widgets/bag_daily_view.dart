import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/state/bag_cubit.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_habit_meta.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_tent.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The bag once habits are chosen: how full it is, one tap per habit for today, and the week.
class BagDailyView extends StatelessWidget {
  const BagDailyView({super.key, required this.state, this.actions = const []});

  final BagState state;
  final List<TentAction> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final snapshot = state.snapshot!;
    final percent = (snapshot.progress * 100).floor();
    final days = state.daysToRamadan;
    return TentScaffold(
      title: l10n.ramadanBagTitle,
      actions: actions,
      tent: bagTent,
      children: [
        TentPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TentTitle(l10n.ramadanBagTitle),
              Semantics(
                container: true,
                label: l10n.bagFilled(percent),
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(
                      premiumLocalized(digits, l10n.bagFilled(percent)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextSize.heading,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StitchProgress(
                      done: (snapshot.progress * BagSnapshot.daysToFill).ceil(),
                      total: BagSnapshot.daysToFill,
                    ),
                  ],
                ),
              ),
              if (days != null && days > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  // Countdowns use Latin digits (the Arabic zero looks like a dot).
                  l10n.bagDaysToRamadan(days),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTextSize.meta,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        TentPage(
          top: AppSpacing.xl,
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(l10n.bagToday, style: _section(scheme)),
                Text(
                  l10n.bagOneTapEach,
                  style: TextStyle(
                    fontSize: AppTextSize.meta,
                    height: 1.8,
                    fontWeight: FontWeight.w700,
                    color: cloth.thread,
                  ),
                ),
              ],
            ),
          ),
        ),
        TentPage(
          child: Column(
            children: [
              for (final (i, habit) in snapshot.enabled.indexed) ...[
                if (i > 0) const ClothSeam(space: AppSpacing.sm),
                _HabitRow(habit: habit, snapshot: snapshot),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ClothBand(
          child: TentPage(child: _Week(snapshot: snapshot)),
        ),
        TentPage(
          top: AppSpacing.lg,
          child: PremiumNote(message: l10n.bagGentle),
        ),
      ],
    );
  }

  static TextStyle _section(ColorScheme scheme) => TextStyle(
    fontFamily: AppFonts.editorial,
    fontSize: AppTextSize.display,
    height: 1.4,
    fontWeight: FontWeight.w700,
    color: scheme.onSurface,
  );
}

/// The days in a row and the last seven days, each a patch once something was done on it.
class _Week extends StatelessWidget {
  const _Week({required this.snapshot});

  final BagSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cloth = ClothColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                premiumNumber(context.digits, snapshot.streak),
                style: TextStyle(
                  fontFamily: AppFonts.editorial,
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: cloth.ochre,
                ),
              ),
              Text(
                l10n.bagStreakLabel,
                style: TextStyle(
                  fontSize: AppTextSize.meta,
                  fontWeight: FontWeight.w700,
                  color: cloth.cream,
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Row(
              children: [
                for (final (i, day) in snapshot.week.indexed)
                  Expanded(
                    child: _Day(
                      day: day,
                      isToday: i == snapshot.week.length - 1,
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

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.isToday});

  final BagDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final name = weekdayName(context.l10n, day.day.weekday);
    return Semantics(
      label: name,
      checked: day.done,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClothTick(
            done: day.done,
            size: 32,
            ring: isToday ? cloth.ochre : cloth.cream.withValues(alpha: 0.5),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _initial(name),
              style: TextStyle(
                fontSize: AppTextSize.meta,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                color: isToday ? cloth.ochre : cloth.cream,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({required this.habit, required this.snapshot});

  final BagHabit habit;
  final BagSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cloth = ClothColors.of(context);
    final done = snapshot.doneToday.contains(habit);
    final byHand = habit.tickedByHand;
    final prayers = snapshot.prayersToday;
    final subtitle = byHand
        ? (done ? l10n.bagDone : l10n.bagTapWhenDone)
        : (done
              ? l10n.bagPrayersAll
              : premiumLocalized(digits, l10n.bagPrayersSoFar(prayers)));
    final onTap = byHand ? () => context.read<BagCubit>().toggle(habit) : null;
    return Semantics(
      button: byHand,
      checked: done,
      label: '${habit.title(l10n)}. $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: BagHabitRow(
        figure: habit.figure,
        title: habit.title(l10n),
        subtitle: subtitle,
        onTap: onTap,
        mark: ClothTick(
          done: done,
          size: 54,
          ring: cloth.thread,
          child: byHand
              ? null
              : Text(
                  premiumNumber(digits, prayers),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: AppFonts.editorial,
                    fontSize: AppTextSize.title,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: cloth.thread,
                  ),
                ),
        ),
      ),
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
