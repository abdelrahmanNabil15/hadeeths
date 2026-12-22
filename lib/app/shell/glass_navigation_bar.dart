import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';

/// One section button in [GlassNavigationBar].
class GlassDestination {
  const GlassDestination({required this.glyph, required this.label});

  final ArtGlyph glyph;
  final String label;
}

/// The app's bottom navigation: a liquid-glass capsule floating over the sections, on Android and
/// iOS alike.
///
/// - The capsule refracts the page scrolling under it (a shader lens on Impeller; frosted "lite"
///   glass where there is no shader). The scaffold hands the space it takes to the pages as
///   bottom padding.
/// - Sizes and behaviour follow iOS 26's own tab bar. The soft highlight lifts off into a glass
///   lens the moment a finger lands, runs to the section under it and follows it along the bar;
///   the icon under the lens grows and takes the accent colour. Letting go chooses that section
///   and the lens settles back into the highlight.
/// - "Increase contrast" draws a solid capsule with no glass; "remove animations" moves the
///   highlight at once, with no lift and no stretch.
/// - The buttons are a Material [NavigationBar], so screen readers hear "tab, 2 of 5, selected"
///   and labels always show next to the icons. Like the system's own tab bar, the labels grow with
///   the text size only a little ([labelMaxScale]), so they stay inside the highlight.
/// - The highlight is a capsule, the same distance from the bar's edge on every side.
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

  /// The capsule's own height, without the space around it (iOS 26's, as are the numbers below).
  static const height = 62.0;

  /// The space between the capsule and the screen's sides and bottom.
  static const margin = 21.0;

  /// The gap between the highlight and the capsule's edge.
  static const inset = 4.0;

  static const iconSize = 26.0;
  static const labelSize = 10.0;

  /// The most the labels grow with the system text size.
  static const labelMaxScale = 1.1;

  /// The resting highlight, for tests.
  @visibleForTesting
  static const highlightKey = ValueKey('glass-nav-highlight');

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar>
    with TickerProviderStateMixin {
  /// The highlight's centre, as a fraction of the bar's width measured from the reading start
  /// (the right in Arabic): 0.5 / n is the first section.
  late final AnimationController _position =
      AnimationController.unbounded(
          vsync: this,
          value: _slot(widget.selectedIndex),
        )
        ..addStatusListener(_settled)
        ..addListener(_moved);

  /// How far the highlight is lifted into glass: 0 at rest, 1 while it travels or is held.
  late final AnimationController _lift = AnimationController.unbounded(
    vsync: this,
  );
  bool _lifted = false;

  /// How near the highlight is to each section, 0 to 1. A section redraws only when its own
  /// value changes, so a slide costs two sections a frame instead of all of them.
  late List<ValueNotifier<double>> _near = _nearNotifiers();

  List<ValueNotifier<double>> _nearNotifiers() => [
    for (var i = 0; i < _count; i++) ValueNotifier(_nearness(i)),
  ];

  double _nearness(int index) =>
      1 - ((_position.value - _slot(index)).abs() * _count).clamp(0.0, 1.0);

  void _setLifted(bool lifted) {
    if (_lifted == lifted) return;
    _lifted = lifted;
    if (context.reduceMotion) {
      _lift.value = lifted ? 1 : 0;
      return;
    }
    _lift.animateWith(
      SpringSimulation(
        lifted ? _liftSpring : _setDownSpring,
        _lift.value,
        lifted ? 1 : 0,
        _lift.velocity,
        snapToEnd: true,
      ),
    );
  }

  /// Up with a small bounce, down without one.
  static final _liftSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 300,
    ratio: 0.65,
  );
  static final _setDownSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 400,
    ratio: 0.9,
  );

  /// Where the current glide ends, or null when nothing is gliding.
  double? _target;
  bool _dragging = false;

  /// A finger is on the bar, so the lens stays up.
  bool _held = false;

  /// Where the finger is, as a fraction like [_position]; the lens trails it by a hair.
  double _finger = 0;
  bool _following = false;
  double _width = 0;
  final double _height = GlassNavigationBar.height;

  int get _count => widget.destinations.length;

  double _slot(int index) => (index + 0.5) / _count;

  /// A soft spring with a little overshoot, like the system's own.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: 0.78,
  );

  @override
  void didUpdateWidget(GlassNavigationBar old) {
    super.didUpdateWidget(old);
    if (old.destinations.length != _count) {
      final stale = _near;
      _near = _nearNotifiers();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final near in stale) {
          near.dispose();
        }
      });
    }
    if (old.selectedIndex != widget.selectedIndex && !_dragging) {
      _glideTo(_slot(widget.selectedIndex));
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _lift.dispose();
    for (final near in _near) {
      near.dispose();
    }
    super.dispose();
  }

  void _glideTo(double target) {
    _following = false;
    if (context.reduceMotion) {
      _position.value = target;
      _setLifted(false);
      return;
    }
    if (!_position.isAnimating && (_position.value - target).abs() < 0.001) {
      _setLifted(_held);
      return;
    }
    _setLifted(true);
    _target = target;
    _position.animateWith(
      SpringSimulation(_spring, _position.value, target, _position.velocity),
    );
  }

  /// The glass sets down as soon as it reaches the section (about a fifth of a second), while
  /// the spring's last small settle carries on under the solid highlight. Waiting for the spring
  /// to rest fully kept the section under glass for over half a second.
  void _moved() {
    for (final (index, near) in _near.indexed) {
      near.value = _nearness(index);
    }
    final target = _target;
    if (target == null || _dragging || _held || !_lifted) return;
    if ((_position.value - target).abs() < _landingDistance / _count) {
      _target = null;
      _setLifted(false);
    }
  }

  /// How close to the section counts as arrived: 5% of a section's width.
  static const _landingDistance = 0.05;

  void _settled(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        !_dragging &&
        !_held &&
        _lifted) {
      _target = null;
      _setLifted(false);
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

  /// Touching the bar picks the lens up and sends it to the section under the finger, before
  /// anything is chosen.
  void _press(PointerDownEvent event) {
    if (context.reduceMotion || _held) return;
    _held = true;
    _setLifted(true);
    _glideTo(_slot(_indexAt(_fractionAt(event.localPosition))));
  }

  /// Sets the lens down on the chosen section. A tap that chooses another one follows in the
  /// same event and sends it there instead.
  void _release(PointerEvent _) {
    if (!_held) return;
    _held = false;
    if (!_dragging) _glideTo(_slot(widget.selectedIndex));
  }

  /// The system took the touch away (a back gesture, a call): nothing is chosen.
  void _cancel(PointerCancelEvent event) {
    _dragging = false;
    _release(event);
  }

  void _dragStart(DragStartDetails details) {
    if (!_held) return;
    _dragging = true;
    _target = null;
    _following = false;
    _setLifted(true);
    _follow(details.localPosition);
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (_dragging) _follow(details.localPosition);
  }

  void _follow(Offset local) {
    _finger = _fractionAt(local);
    // One run for the whole slide: starting a new one on every move would never let it get past
    // its first, still, frame.
    if (_following) return;
    _following = true;
    _position.animateWith(_Follow(_position.value, () => _finger));
  }

  void _dragEnd([DragEndDetails? _]) {
    if (!_dragging) return;
    _dragging = false;
    final index = _indexAt(_finger);
    if (index != widget.selectedIndex) {
      widget.haptics.selection();
      widget.onDestinationSelected(index);
    }
    _glideTo(_slot(index));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final solid = MediaQuery.highContrastOf(context);
    final padding = MediaQuery.paddingOf(context);
    final android = Theme.of(context).platform == TargetPlatform.android;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left + GlassNavigationBar.margin,
        AppSpacing.sm,
        padding.right + GlassNavigationBar.margin,
        // iOS sets its bar this far up whatever the home indicator's inset; Android's buttons
        // need their whole inset.
        android
            ? math.max(padding.bottom, GlassNavigationBar.margin)
            : GlassNavigationBar.margin,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
            height: _height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: solid
                      ? _SolidCapsule(scheme: scheme)
                      : android
                      ? _FrostedCapsule(scheme: scheme)
                      : LiquidGlassLens(style: _capsuleStyle(scheme)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GlassNavigationBar.inset,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _width = constraints.maxWidth;
                      return Listener(
                        onPointerDown: _press,
                        onPointerUp: _release,
                        onPointerCancel: _cancel,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragStart: _dragStart,
                          onHorizontalDragUpdate: _dragUpdate,
                          onHorizontalDragEnd: _dragEnd,
                          onHorizontalDragCancel: _dragEnd,
                          child: _sections(context, scheme, solid: solid),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sections(
    BuildContext context,
    ColorScheme scheme, {
    required bool solid,
  }) => Stack(
    clipBehavior: Clip.none,
    children: [
      // Under the icons and labels, so the section being chosen is never hidden behind the glass.
      ExcludeSemantics(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_position, _lift]),
              builder: (context, _) => _highlight(context, scheme, solid),
            ),
          ),
        ),
      ),
      // NavigationBar adds the system's bottom inset itself; the capsule already sits above it.
      MediaQuery.removePadding(
        context: context,
        removeBottom: true,
        removeLeft: true,
        removeRight: true,
        child: _buttons(scheme),
      ),
    ],
  );

  Widget _buttons(ColorScheme scheme) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: GlassNavigationBar.labelMaxScale,
    child: NavigationBar(
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      height: GlassNavigationBar.height,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelPadding: EdgeInsets.zero,
      destinations: [
        for (final (index, destination) in widget.destinations.indexed)
          AnimatedBuilder(
            animation: Listenable.merge([_near[index], _lift]),
            builder: (context, _) =>
                _section(scheme, _near[index].value, destination),
          ),
      ],
    ),
  );

  /// A section's icon and label: the nearer the highlight, the closer to the accent colour, and
  /// a little larger under the lifted lens.
  Widget _section(
    ColorScheme scheme,
    double near,
    GlassDestination destination,
  ) {
    final color = Color.lerp(scheme.onSurface, scheme.primary, near)!;
    final icon = Transform.scale(
      scale: 1 + 0.16 * near * _lift.value,
      child: ArtIcon(
        destination.glyph,
        size: GlassNavigationBar.iconSize,
        mono: color,
      ),
    );
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: GlassNavigationBar.labelSize,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
      child: NavigationDestination(
        icon: icon,
        label: destination.label,
        // Holding a section keeps the lens on it, as on iOS, instead of showing its name again.
        tooltip: '',
      ),
    );
  }

  /// The highlight, and the glass it lifts into: taller than the bar, so it reads as picked up,
  /// and longer the faster it moves. It is painted, not a second lens: another pass over the
  /// screen behind it took more than a frame on a mid-range phone.
  Widget _highlight(BuildContext context, ColorScheme scheme, bool solid) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fraction = rtl ? 1 - _position.value : _position.value;
    final lift = solid ? 0.0 : _lift.value;
    final stretch = lift * math.min(0.16, _position.velocity.abs() * 0.035);
    final width = (_width / _count + 16 * lift) * (1 + stretch);
    final height =
        (GlassNavigationBar.height - 2 * GlassNavigationBar.inset + 18 * lift) *
        (1 - stretch * 0.6);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: fraction * _width - width / 2,
          top: (GlassNavigationBar.height - height) / 2,
          width: width,
          height: height,
          child: CustomPaint(
            key: GlassNavigationBar.highlightKey,
            painter: _HighlightPainter(
              lift: lift.clamp(0.0, 1.0),
              fill: scheme.onSurface.withValues(alpha: 0.1),
              light: scheme.brightness == Brightness.light,
            ),
          ),
        ),
      ],
    );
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

/// Runs after a target that keeps moving, closing most of the gap within two or three frames.
class _Follow extends Simulation {
  _Follow(this._x, this._target);

  final double Function() _target;
  double _x;
  double _velocity = 0;
  double _time = 0;

  static const _rate = 45.0;

  @override
  double x(double time) {
    final dt = time - _time;
    if (dt > 0) {
      final target = _target();
      final next = target + (_x - target) * math.exp(-_rate * dt);
      _velocity = (next - _x) / dt;
      _x = next;
      _time = time;
    }
    return _x;
  }

  @override
  double dx(double time) => _velocity;

  /// Lasts as long as the finger is down.
  @override
  bool isDone(double time) => false;
}

/// A flat tint at rest that clears into a bright-rimmed drop of glass as it lifts.
class _HighlightPainter extends CustomPainter {
  const _HighlightPainter({
    required this.lift,
    required this.fill,
    required this.light,
  });

  final double lift;
  final Color fill;
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      box,
      Radius.circular(size.shortestSide / 2),
    );
    if (lift < 1) {
      canvas.drawRRect(
        shape,
        Paint()..color = fill.withValues(alpha: fill.a * (1 - lift)),
      );
    }
    if (lift <= 0) return;
    Color white(double alpha) => Color.fromRGBO(255, 255, 255, alpha * lift);
    canvas
      // The shade it casts, just outside its edge.
      ..drawRRect(
        shape.inflate(0.8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Color.fromRGBO(0, 0, 0, (light ? 0.09 : 0.3) * lift),
      )
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: light
                ? [white(0.5), white(0.22), white(0.42)]
                : [white(0.16), white(0.06), white(0.12)],
          ).createShader(box),
      )
      // The rim catches the light at the top left and the bottom right.
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: light
                ? [white(1), white(0.45), white(0.95)]
                : [white(0.6), white(0.14), white(0.45)],
          ).createShader(box),
      );
  }

  @override
  bool shouldRepaint(_HighlightPainter old) =>
      old.lift != lift || old.fill != fill || old.light != light;
}

/// The capsule on Android: one blur of the page behind, a tint and a painted rim. The full lens
/// reads the screen twice and bends it, which mid-range phones cannot do within a frame.
class _FrostedCapsule extends StatelessWidget {
  const _FrostedCapsule({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final light = scheme.brightness == Brightness.light;
    final radius = BorderRadius.circular(GlassNavigationBar.height / 2);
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
