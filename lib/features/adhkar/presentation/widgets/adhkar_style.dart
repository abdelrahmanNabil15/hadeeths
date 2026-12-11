import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// How a category of adhkar looks: its picture and its colour, so each time of day can be told
/// apart at a glance (sunrise gold for the morning, dusk blue for the evening, the brand's emerald
/// after the prayer, a night violet for sleep, a fresh teal on waking). The colour only tints
/// backgrounds, rings and icons; text stays in the theme's own colours, so contrast never depends
/// on it.
class AdhkarStyle {
  const AdhkarStyle({
    required this.icon,
    required this.accent,
    required this.title,
  });

  final IconData icon;
  final Color accent;
  final String title;

  static AdhkarStyle of(BuildContext context, AdhkarCategory category) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    Color pick(int day, int night) => Color(light ? day : night);
    return switch (category) {
      AdhkarCategory.morning => AdhkarStyle(
        icon: Icons.wb_sunny_rounded,
        accent: AppColors.of(context).gold,
        title: l10n.adhkarMorning,
      ),
      AdhkarCategory.evening => AdhkarStyle(
        icon: Icons.nights_stay_rounded,
        accent: pick(0xFF4B5BA6, 0xFF9AA8F0),
        title: l10n.adhkarEvening,
      ),
      AdhkarCategory.afterPrayer => AdhkarStyle(
        icon: Icons.mosque_rounded,
        accent: scheme.primary,
        title: l10n.adhkarAfterPrayer,
      ),
      AdhkarCategory.sleep => AdhkarStyle(
        icon: Icons.bedtime_rounded,
        accent: pick(0xFF6B4FA0, 0xFFB9A2E8),
        title: l10n.adhkarSleep,
      ),
      AdhkarCategory.waking => AdhkarStyle(
        icon: Icons.wb_twilight_rounded,
        accent: pick(0xFF1F7F7F, 0xFF7FD1CF),
        title: l10n.adhkarWaking,
      ),
    };
  }
}
