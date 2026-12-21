import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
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

/// The gold gradient used on the emerald card's main action, top to bottom.
List<Color> premiumGoldFace(AppColors colors) => [
  Color.lerp(colors.heroAccent, Colors.white, 0.28)!,
  colors.heroAccent,
  Color.lerp(colors.heroAccent, Colors.black, 0.12)!,
];

/// Shared pieces of the Ramadan preparation screens (make-up fasts, Ramadan bag).

/// The faint star lattice behind the whole screen.
class PremiumCanvas extends StatelessWidget {
  const PremiumCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(
          child: GeometricPattern(
            color: scheme.onSurface.withValues(alpha: 0.045),
            tileSize: 72,
          ),
        ),
        child,
      ],
    );
  }
}

/// A soft raised surface: light card, hairline edge, one wide shadow.
class PremiumSurface extends StatelessWidget {
  const PremiumSurface({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg + 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: AppShadows.soft(scheme),
      ),
      child: child,
    );
  }
}

/// A large rounded button with a gradient face and a coloured glow, pressed like the other big
/// cards. [colors] run from the top of the button to the bottom.
class PremiumBigButton extends StatelessWidget {
  const PremiumBigButton({
    super.key,
    required this.label,
    required this.colors,
    required this.foreground,
    required this.glow,
    this.icon,
    this.onTap,
  });

  final String label;
  final List<Color> colors;
  final Color foreground;
  final Color glow;
  final IconData? icon;

  /// Null shows the button as done and not pressable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
            boxShadow: [
              BoxShadow(
                color: glow.withValues(alpha: 0.32),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 62),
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
                            fontWeight: FontWeight.w800,
                            color: foreground,
                          ),
                        ),
                      ),
                      if (icon != null) ...[
                        const SizedBox(width: AppSpacing.md),
                        Icon(icon, color: foreground, size: 26),
                      ],
                    ],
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

/// A rounded choice: filled when chosen, a hairline outline when not.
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
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: selected ? scheme.primary : scheme.outlineVariant,
        width: selected ? 0 : 1.5,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: foreground),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: AppTextSize.heading,
                      fontWeight: FontWeight.w800,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short, soft note on a warm tint with a small icon.
class PremiumNote extends StatelessWidget {
  const PremiumNote({
    super.key,
    required this.icon,
    required this.message,
    required this.tint,
  });

  final IconData icon;
  final String message;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tint.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            ExcludeSemantics(child: Icon(icon, color: tint, size: 24)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: AppTextSize.body,
                  height: 1.65,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
