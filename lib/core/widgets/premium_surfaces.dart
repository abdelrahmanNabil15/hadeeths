import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Zero is written with a Western digit: the Arabic-Indic zero looks like a dot in Cairo.
String premiumNumber(Digits digits, int n) => n == 0 ? '0' : digits.format(n);

/// [digits] applied to every number in [text] except a lone zero (see [premiumNumber]).
String premiumLocalized(Digits digits, String text) => text.replaceAllMapped(
  RegExp(r'\d+'),
  (m) => m[0] == '0' ? '0' : digits.localize(m[0]!),
);

/// "day" / "days" in the right form for [n], without the number (shown big beside it).
String premiumUnit(AppLocalizations l10n, int n) =>
    l10n.qadaDayUnit(n).replaceAll(RegExp(r'[0-9٠-٩]+\s*'), '').trim();

/// Shared controls of the Ramadan preparation screens, cut and sewn like the tent over them.

/// A strip of cloth to press: a flat face, a line of stitches inside its edge and a firm edge of
/// shade under it.
class PremiumBigButton extends StatelessWidget {
  const PremiumBigButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.gold = false,
  });

  final String label;
  final IconData? icon;

  /// Null shows the button as done and not pressable.
  final VoidCallback? onTap;

  /// Ochre cloth, for a button that lies on emerald.
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final enabled = onTap != null;
    final face = !enabled
        ? scheme.surfaceContainerHigh
        : gold
        ? cloth.ochre
        : cloth.madder;
    final ink = !enabled
        ? scheme.onSurface
        : gold
        ? cloth.onOchre
        : cloth.cream;
    final radius = BorderRadius.circular(AppRadius.control);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: face,
            boxShadow: [
              if (enabled)
                BoxShadow(
                  color: Color.lerp(face, Colors.black, 0.42)!,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: CustomPaint(
            painter: SewnEdgePainter(
              color: ink.withValues(alpha: enabled ? 0.6 : 0.3),
              radius: AppRadius.control - 5,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppFonts.ui,
                              fontSize: AppTextSize.heading,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                        ),
                        if (icon != null) ...[
                          const SizedBox(width: AppSpacing.md),
                          AppIcon(icon, color: ink, size: 22),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A choice cut from cloth: a sewn emerald piece when chosen, only its chalk outline when not.
class PremiumPill extends StatelessWidget {
  const PremiumPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final foreground = selected ? cloth.cream : scheme.onSurface;
    final radius = BorderRadius.circular(AppRadius.control);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? cloth.leaf : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: CustomPaint(
            painter: SewnEdgePainter(
              color: selected
                  ? cloth.cream.withValues(alpha: 0.7)
                  : scheme.outline,
              inset: selected ? 4 : 1,
              radius: AppRadius.control - (selected ? 4 : 1),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 62),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      AppIcon(icon, size: 18, color: foreground),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: AppTextSize.heading,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: foreground,
                        ),
                      ),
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

/// A quiet word at the end of a section, under a small sewn star. No box around it.
class PremiumNote extends StatelessWidget {
  const PremiumNote({super.key, required this.message, this.strong = false});

  final String message;

  /// Larger, for good news.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          children: [
            const ClothStar(size: 20),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: strong ? AppFonts.editorial : null,
                fontSize: strong ? AppTextSize.display : AppTextSize.meta + 1,
                height: strong ? 1.4 : 1.7,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                color: strong ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
