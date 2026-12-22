import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_habit_meta.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_tent.dart';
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
    final count = _chosen.length;
    final label = count == 0
        ? l10n.bagPickerBody
        : premiumLocalized(
            context.digits,
            widget.editing ? l10n.bagSave(count) : l10n.bagStart(count),
          );
    return TentScaffold(
      title: l10n.ramadanBagTitle,
      tent: bagTent,
      bottom: ContentWidth(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.md,
          ).withBottomInset(context),
          child: PremiumBigButton(
            label: label,
            onTap: count == 0 ? null : () => widget.onDone({..._chosen}),
          ),
        ),
      ),
      children: [
        TentPage(
          child: TentTitle(
            l10n.bagPickerTitle,
            subtitle: l10n.bagPickerBody,
            size: 32,
          ),
        ),
        TentPage(
          top: AppSpacing.sm,
          child: Column(
            children: [
              for (final (i, habit) in BagHabit.values.indexed) ...[
                if (i > 0) const ClothSeam(space: AppSpacing.sm),
                Semantics(
                  button: true,
                  checked: _chosen.contains(habit),
                  label: '${habit.title(l10n)}. ${habit.hint(l10n)}',
                  excludeSemantics: true,
                  onTap: () => _toggle(habit),
                  child: BagHabitRow(
                    figure: habit.figure,
                    title: habit.title(l10n),
                    subtitle: habit.hint(l10n),
                    onTap: () => _toggle(habit),
                    mark: ClothTick(done: _chosen.contains(habit)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
