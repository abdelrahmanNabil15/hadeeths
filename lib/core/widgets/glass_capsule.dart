import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// The glass of the bars that float at the foot of the screen: the navigation bar, and the
/// recitation in its place. iOS gets the refracting lens, Android one blur with a painted rim, and
/// "increase contrast" a solid capsule.
class GlassCapsule extends StatelessWidget {
  const GlassCapsule({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (MediaQuery.highContrastOf(context)) {
      return _SolidCapsule(scheme: scheme);
    }
    return Theme.of(context).platform == TargetPlatform.android
        ? _FrostedCapsule(scheme: scheme)
        : LiquidGlassLens(style: _capsuleStyle(scheme));
  }

  /// The capsule's glass, tinted with the app's ivory (or night green). Frosted enough that the
  /// page's words never run into the labels.
  static LiquidGlassStyle _capsuleStyle(ColorScheme scheme) {
    final light = scheme.brightness == Brightness.light;
    return LiquidGlassStyle(
      shape: const LiquidGlassShape(
        cornerStyle: LiquidGlassCornerStyle.continuousRoundedRectangle,
        cornerRadius: 100,
      ),
      specular: const LiquidGlassLight.specular(),
      color: scheme.surfaceContainerLowest.withValues(
        alpha: light ? 0.74 : 0.62,
      ),
      saturation: 1.15,
      blur: 11,
      refractionIndex: 1.1,
      refractionWidth: 16,
      shadow: LiquidGlassShadow(blur: 24, opacity: light ? 0.16 : 0.3),
    );
  }
}

/// The capsule on Android: one blur of the page behind, a tint and a painted rim. The full lens
/// reads the screen twice and bends it, which mid-range phones cannot do within a frame.
class _FrostedCapsule extends StatelessWidget {
  const _FrostedCapsule({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final light = scheme.brightness == Brightness.light;
    final radius = BorderRadius.circular(AppRadius.pill);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: light ? 0.16 : 0.3),
            blurRadius: 24,
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 11, sigmaY: 11),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest.withValues(
                alpha: light ? 0.74 : 0.62,
              ),
              borderRadius: radius,
              border: Border.all(
                color: Colors.white.withValues(alpha: light ? 0.8 : 0.16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The capsule with "increase contrast" on: opaque, with a clear edge.
class _SolidCapsule extends StatelessWidget {
  const _SolidCapsule({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: scheme.outline, width: AppBorders.hairline),
      boxShadow: AppShadows.soft(scheme),
    ),
  );
}
