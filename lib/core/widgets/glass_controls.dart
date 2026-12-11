import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/haptics/haptics.dart';

/// Whether the liquid-glass controls draw glass here. "Increase contrast" and "remove animations"
/// get the plain Material control instead: a solid, high-contrast shape with no swell or bounce.
bool glassControlsAllowed(BuildContext context) =>
    !MediaQuery.highContrastOf(context) &&
    !MediaQuery.disableAnimationsOf(context);

/// An on/off switch in the liquid-glass style: the thumb is picked up as a glass lens, follows the
/// finger, and settles back into a solid pill. It mirrors in Arabic (on is the start side, as with
/// the system switch) and tells a screen reader its state. The glass package draws no semantics,
/// so they are added here and its own tree is hidden.
///
/// Disabled ([onChanged] null) it is drawn faded and ignores touches. With [glassControlsAllowed]
/// false it is a Material [Switch].
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
    this.haptics = const SystemHaptics(),
  });

  final bool value;

  /// Null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Track colour while on; the theme's emerald by default.
  final Color? activeColor;

  /// Track colour while off.
  final Color? inactiveColor;

  /// Colour of the resting thumb; white by default.
  final Color? thumbColor;

  /// Used by the Material fallback. The glass switch ticks by itself, so it is not called twice.
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    if (!glassControlsAllowed(context)) {
      return Switch(
        value: value,
        onChanged: onChanged == null
            ? null
            : (on) {
                haptics.selection();
                onChanged(on);
              },
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final glass = LiquidGlassSwitch(
      value: value,
      onChanged: onChanged ?? (_) {},
      // In the dark theme the primary is a pale mint the white thumb disappears on, so "on" is
      // the deeper emerald of the selected navigation pill there.
      activeColor:
          activeColor ?? (dark ? scheme.primaryContainer : scheme.primary),
      inactiveColor:
          inactiveColor ??
          (dark
              ? Colors.white.withValues(alpha: 0.2)
              : scheme.outline.withValues(alpha: 0.32)),
      thumbColor: thumbColor ?? Colors.white,
    );
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: ExcludeSemantics(
        child: IgnorePointer(
          ignoring: onChanged == null,
          child: Opacity(
            opacity: onChanged == null ? 0.4 : 1,
            // The package always puts "on" on the right; mirroring the whole control keeps the
            // drag, the travel and the light consistent in Arabic.
            child: Transform.flip(flipX: rtl, child: glass),
          ),
        ),
      ),
    );
  }
}

/// A slider in the liquid-glass style: the thumb lifts into a glass lens while it is carried and
/// the track stretches at the ends. Mirrors in Arabic and is adjustable with a screen reader
/// (swipe up or down), announcing [semanticValue].
///
/// With [divisions] the value snaps to that many steps, as with Material's slider. With
/// [glassControlsAllowed] false it is a Material [Slider].
class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticValue,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;

  /// Null disables the slider.
  final ValueChanged<double>? onChanged;

  /// What a value reads as ("120%"), for screen readers and the Material value label.
  final String Function(double value) semanticValue;

  /// What the slider sets, when nothing around it says so.
  final String? label;

  double _snap(double raw) {
    final clamped = raw.clamp(min, max);
    final steps = divisions;
    if (steps == null || steps <= 0) return clamped;
    final step = (max - min) / steps;
    return min + ((clamped - min) / step).round() * step;
  }

  double get _step {
    final steps = divisions;
    return steps == null || steps <= 0 ? (max - min) / 10 : (max - min) / steps;
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    if (!glassControlsAllowed(context)) {
      final slider = Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: semanticValue(value),
        semanticFormatterCallback: semanticValue,
        onChanged: onChanged,
      );
      return label == null ? slider : Semantics(label: label, child: slider);
    }
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final up = _snap(value + _step);
    final down = _snap(value - _step);
    return Semantics(
      slider: true,
      label: label,
      enabled: onChanged != null,
      value: semanticValue(value),
      increasedValue: up == value ? null : semanticValue(up),
      decreasedValue: down == value ? null : semanticValue(down),
      onIncrease: onChanged == null || up == value ? null : () => onChanged(up),
      onDecrease: onChanged == null || down == value
          ? null
          : () => onChanged(down),
      child: ExcludeSemantics(
        child: IgnorePointer(
          ignoring: onChanged == null,
          child: Opacity(
            opacity: onChanged == null ? 0.4 : 1,
            child: LayoutBuilder(
              builder: (context, constraints) => Transform.flip(
                flipX: rtl,
                child: LiquidGlassSlider(
                  width: constraints.maxWidth,
                  value: value.clamp(min, max),
                  minimumValue: min,
                  maximumValue: max,
                  activeColor: scheme.primary,
                  inactiveColor: dark
                      ? Colors.white.withValues(alpha: 0.18)
                      : scheme.outline.withValues(alpha: 0.3),
                  thumbColor: Colors.white,
                  onChanged: (raw) {
                    final next = _snap(raw);
                    if (next != value) onChanged?.call(next);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
