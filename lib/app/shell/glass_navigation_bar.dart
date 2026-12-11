import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';

/// One section button in [GlassNavigationBar].
class GlassDestination {
  const GlassDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// The app's bottom navigation: a liquid-glass capsule floating over the sections, on Android and
/// iOS alike.
///
/// - The capsule refracts the page scrolling under it (a shader lens on Impeller; frosted "lite"
///   glass where there is no shader). The scaffold hands the space it takes to the pages as
///   bottom padding.
/// - The selection moves the way iOS 26's tab bar does: the soft highlight lifts off into a glass
///   lens that bends the icons under it, stretches as it sets off and squashes as it stops, then
///   settles back into the highlight. A finger can also slide it across the bar; it lands on the
///   section under it.
/// - "Increase contrast" draws a solid capsule with no glass; "remove animations" moves the
///   highlight at once, with no lift and no stretch.
/// - The buttons are a Material [NavigationBar], so screen readers hear "tab, 2 of 4, selected"
///   and labels always show next to the icons.
class GlassNavigationBar extends StatefulWidget {
  const GlassNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.haptics = const SystemHaptics(),
  });

  final List<GlassDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// A light tick when a slide lands on another section.
  final Haptics haptics;

  /// The capsule's own height, without the space around it.
  static const height = 68.0;

  /// The gap between the highlight and the capsule's edge.
  static const inset = 6.0;

  /// The resting highlight, for tests.
  @visibleForTesting
  static const highlightKey = ValueKey('glass-nav-highlight');

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar>
    with SingleTickerProviderStateMixin {
  /// The highlight's centre, as a fraction of the bar's width measured from the reading start
  /// (the right in Arabic): 0.5 / n is the first section.
  late final AnimationController _position =
      AnimationController.unbounded(
          vsync: this,
          value: _slot(widget.selectedIndex),
        )
        ..addStatusListener(_settled)
        ..addListener(_arriving);

  /// Whether the highlight is lifted into glass: while it travels or is held.
  bool _lifted = false;

  /// Where the current glide ends, or null when nothing is gliding.
  double? _target;
  bool _dragging = false;
  double _width = 0;

  int get _count => widget.destinations.length;

  double _slot(int index) => (index + 0.5) / widget.destinations.length;

  /// A soft spring with a little overshoot, like the system's own.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: 0.78,
  );

  @override
  void didUpdateWidget(GlassNavigationBar old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex && !_dragging) {
      _glideTo(_slot(widget.selectedIndex));
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _glideTo(double target) {
    if (context.reduceMotion) {
      _position.value = target;
      if (_lifted) setState(() => _lifted = false);
      return;
    }
    if ((_position.value - target).abs() < 0.001) {
      if (_lifted) setState(() => _lifted = false);
      return;
    }
    setState(() => _lifted = true);
    _target = target;
    _position.animateWith(
      SpringSimulation(_spring, _position.value, target, _position.velocity),
    );
  }

  /// The glass sets down as soon as it reaches the section (about a fifth of a second), while
  /// the spring's last small settle carries on under the solid highlight. Waiting for the spring
  /// to rest fully kept the section under glass for over half a second.
  void _arriving() {
    final target = _target;
    if (target == null || _dragging || !_lifted) return;
    if ((_position.value - target).abs() < _landingDistance / _count) {
      _target = null;
      setState(() => _lifted = false);
    }
  }

  /// How close to the section counts as arrived: 5% of a section's width.
  static const _landingDistance = 0.05;

  void _settled(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_dragging && _lifted) {
      _target = null;
      setState(() => _lifted = false);
    }
  }

  /// The pointer's place along the bar, as the same reading-start fraction as [_position].
  double _fractionAt(Offset local) {
    if (_width <= 0) return _position.value;
    final fromLeft = (local.dx / _width).clamp(0.0, 1.0);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fraction = rtl ? 1 - fromLeft : fromLeft;
    // The highlight stays whole inside the bar.
    final half = 0.5 / _count;
    return fraction.clamp(half, 1 - half);
  }

  int _indexAt(double fraction) =>
      (fraction * _count).floor().clamp(0, _count - 1);

  void _dragStart(DragStartDetails details) {
    if (context.reduceMotion) return;
    _dragging = true;
    _target = null;
    _position.stop();
    setState(() => _lifted = true);
    _position.value = _fractionAt(details.localPosition);
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    _position.value = _fractionAt(details.localPosition);
  }

  void _dragEnd([DragEndDetails? _]) {
    if (!_dragging) return;
    _dragging = false;
    final index = _indexAt(_position.value);
    if (index != widget.selectedIndex) {
      widget.haptics.selection();
      widget.onDestinationSelected(index);
    }
    _glideTo(_slot(index));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final solid = MediaQuery.highContrastOf(context);
    final padding = MediaQuery.paddingOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left + AppSpacing.lg,
        AppSpacing.sm,
        padding.right + AppSpacing.lg,
        padding.bottom > 0 ? padding.bottom : AppSpacing.md,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
            height: GlassNavigationBar.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: _dragStart,
                  onHorizontalDragUpdate: _dragUpdate,
                  onHorizontalDragEnd: _dragEnd,
                  onHorizontalDragCancel: _dragEnd,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: solid
                            ? _SolidCapsule(scheme: scheme)
                            : LiquidGlassLens(
                                style: _capsuleStyle(scheme, light: light),
                              ),
                      ),
                      // The highlight at rest, under the icons; it gives way to the glass while
                      // the selection travels.
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: AnimatedBuilder(
                            animation: _position,
                            builder: (context, _) => _RestHighlight(
                              fraction: _position.value,
                              count: _count,
                              color: scheme.primaryContainer,
                              visible: !_lifted || solid,
                            ),
                          ),
                        ),
                      ),
                      // The lifted glass travels under the icons and labels, so the section being
                      // chosen is never hidden behind the lens, whatever the renderer.
                      if (!solid)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ExcludeSemantics(
                              child: AnimatedBuilder(
                                animation: _position,
                                builder: (context, _) => _glassPill(context),
                              ),
                            ),
                          ),
                        ),
                      // NavigationBar adds the system's bottom inset itself; the capsule already
                      // sits above it.
                      MediaQuery.removePadding(
                        context: context,
                        removeBottom: true,
                        removeLeft: true,
                        removeRight: true,
                        child: _buttons(scheme),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttons(ColorScheme scheme) => NavigationBar(
    selectedIndex: widget.selectedIndex,
    onDestinationSelected: widget.onDestinationSelected,
    backgroundColor: Colors.transparent,
    indicatorColor: Colors.transparent,
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    height: GlassNavigationBar.height,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: AppTextSize.meta - 1,
        height: 1.2,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w700
            : FontWeight.w500,
        color: states.contains(WidgetState.selected)
            ? scheme.onPrimaryContainer
            : scheme.onSurfaceVariant,
      ),
    ),
    destinations: [
      for (final destination in widget.destinations)
        NavigationDestination(
          icon: Icon(destination.icon, color: scheme.onSurfaceVariant),
          selectedIcon: Icon(
            destination.selectedIcon,
            color: scheme.onPrimaryContainer,
          ),
          label: destination.label,
        ),
    ],
  );

  /// The lifted selection: a clear lens under the icons, a little larger than the bar's own
  /// highlight, so it reads as picked up.
  Widget _glassPill(BuildContext context) {
    final slotWidth = _width / _count;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fraction = _position.value;
    final x = (rtl ? 1 - fraction : fraction) * _width;
    final rest = Size(
      math.max(0, slotWidth - 2 * GlassNavigationBar.inset),
      GlassNavigationBar.height - 2 * GlassNavigationBar.inset,
    );
    return LiquidGlassMotionPill(
      center: Offset(x, GlassNavigationBar.height / 2),
      active: _lifted,
      restSize: rest,
      activeSize: Size(rest.width + 14, GlassNavigationBar.height + 6),
      // Sets down in about a quarter of a second (the package's default takes over half a
      // second, which read as the bar lagging behind the tap).
      contractStiffness: 400,
      contractDamping: 34,
      style: const LiquidGlassStyle(
        shape: LiquidGlassShape(
          cornerStyle: LiquidGlassCornerStyle.continuousRoundedRectangle,
          cornerRadius: 100,
        ),
        specular: LiquidGlassLight.specular(),
        color: Color(0x1CFFFFFF),
        blur: 1.5,
        refractionIndex: 1.021,
        refractionWidth: 18,
        magnification: 1.08,
      ),
    );
  }

  /// The capsule's glass, tinted with the app's ivory (or night green) so the bar belongs to the
  /// palette instead of looking like a system grey.
  static LiquidGlassStyle _capsuleStyle(
    ColorScheme scheme, {
    required bool light,
  }) => LiquidGlassStyle(
    shape: const LiquidGlassShape(
      cornerStyle: LiquidGlassCornerStyle.continuousRoundedRectangle,
      cornerRadius: 100,
    ),
    specular: const LiquidGlassLight.specular(),
    color: scheme.surfaceContainerLowest.withValues(alpha: light ? 0.62 : 0.55),
    saturation: light ? 1.8 : 1.2,
    blur: 2.5,
    refractionIndex: 1.2,
    refractionWidth: 16,
    shadow: LiquidGlassShadow(blur: 24, opacity: light ? 0.12 : 0.3),
  );
}

/// The flat highlight under the selected section, following [fraction].
class _RestHighlight extends StatelessWidget {
  const _RestHighlight({
    required this.fraction,
    required this.count,
    required this.color,
    required this.visible,
  });

  final double fraction;
  final int count;
  final Color color;
  final bool visible;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional(
      count == 1 ? 0 : (fraction * count - 0.5) / (count - 1) * 2 - 1,
      0,
    ),
    child: FractionallySizedBox(
      widthFactor: 1 / count,
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.all(GlassNavigationBar.inset),
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: context.motion(AppMotion.short),
          child: DecoratedBox(
            key: GlassNavigationBar.highlightKey,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
      ),
    ),
  );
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
