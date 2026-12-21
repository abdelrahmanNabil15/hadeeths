import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_art.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_habit_meta.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Choosing what goes in the bag: one to three habits, with the first two chosen to begin with.
class BagPickerView extends StatefulWidget {
  const BagPickerView({
    super.key,
    required this.initial,
    required this.editing,
    required this.onDone,
  });

  /// The habits ticked when the screen opens (the current ones when editing).
  final Set<BagHabit> initial;

  /// True when changing an existing choice: the button says "Save" and not "Start".
  final bool editing;

  final ValueChanged<Set<BagHabit>> onDone;

  @override
  State<BagPickerView> createState() => _BagPickerViewState();
}

class _BagPickerViewState extends State<BagPickerView> {
  late final Set<BagHabit> _chosen = {...widget.initial};

  void _toggle(BagHabit habit) => setState(() {
    if (!_chosen.remove(habit)) _chosen.add(habit);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final count = _chosen.length;
    final label = count == 0
        ? l10n.bagPickerBody
        : premiumLocalized(
            digits,
            widget.editing ? l10n.bagSave(count) : l10n.bagStart(count),
          );
    return PremiumCanvas(
      child: ContentWidth(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                children: [
                  const Center(child: BagArt(height: 170)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.bagPickerTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 34,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.bagPickerBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.body,
                      height: 1.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final habit in BagHabit.values) ...[
                    _HabitCard(
                      habit: habit,
                      selected: _chosen.contains(habit),
                      onTap: () => _toggle(habit),
                      colors: colors,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ).withBottomInset(context),
              child: PremiumBigButton(
                label: label,
                icon: Icons.nightlight_round,
                colors: count == 0
                    ? [
                        scheme.surfaceContainerHigh,
                        scheme.surfaceContainerHighest,
                      ]
                    : [
                        Color.lerp(scheme.primary, Colors.white, 0.22)!,
                        scheme.primary,
                      ],
                foreground: count == 0
                    ? scheme.onSurfaceVariant
                    : scheme.onPrimary,
                glow: count == 0 ? scheme.shadow : scheme.primary,
                onTap: count == 0 ? null : () => widget.onDone({..._chosen}),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.selected,
    required this.onTap,
    required this.colors,
  });

  final BagHabit habit;
  final bool selected;
  final VoidCallback onTap;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(24);
    return Semantics(
      button: true,
      checked: selected,
      label: '${habit.title(l10n)}. ${habit.hint(l10n)}',
      excludeSemantics: true,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected
              ? Color.lerp(
                  scheme.surfaceContainerLowest,
                  colors.heroAccent,
                  0.1,
                )
              : scheme.surfaceContainerLowest,
          border: Border.all(
            color: selected ? colors.heroAccent : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected ? AppShadows.soft(scheme) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            canRequestFocus: false,
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    _Box(selected: selected),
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
                            habit.hint(l10n),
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
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(habit.icon, color: scheme.primary, size: 28),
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

class _Box extends StatelessWidget {
  const _Box({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: context.motion(AppMotion.short),
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: selected ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: 2,
        ),
      ),
      child: selected
          ? Icon(Icons.check_rounded, color: scheme.onPrimary, size: 24)
          : null,
    );
  }
}
