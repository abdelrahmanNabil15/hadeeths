import 'package:flutter/material.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Text and icon of each habit, shared by the picker and the daily list.
extension BagHabitMeta on BagHabit {
  IconData get icon => switch (this) {
    BagHabit.wird => Icons.menu_book_outlined,
    BagHabit.prayerOnTime => Icons.notifications_none_rounded,
    BagHabit.adhkar => Icons.wb_twilight,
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
