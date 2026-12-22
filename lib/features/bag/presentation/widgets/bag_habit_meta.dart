import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Text and picture of each habit, shared by the picker and the daily list.
extension BagHabitMeta on BagHabit {
  ClothFigure get figure => switch (this) {
    BagHabit.wird => ClothFigure.mushaf,
    BagHabit.prayerOnTime => ClothFigure.mat,
    BagHabit.adhkar => ClothFigure.beads,
  };

  String title(AppLocalizations l10n) => switch (this) {
    BagHabit.wird => l10n.bagHabitWird,
    BagHabit.prayerOnTime => l10n.bagHabitPrayers,
    BagHabit.adhkar => l10n.bagHabitAdhkar,
  };

  String hint(AppLocalizations l10n) => switch (this) {
    BagHabit.wird => l10n.bagHabitWirdHint,
    BagHabit.prayerOnTime => l10n.bagHabitPrayersHint,
    BagHabit.adhkar => l10n.bagHabitAdhkarHint,
  };
}
