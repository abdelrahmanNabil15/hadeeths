import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// One section of the bar.
class TentDestination {
  const TentDestination({required this.glyph, required this.label});

  final ArtGlyph glyph;
  final String label;
}

/// The app's bottom navigation, on Android and iOS alike: a strip of khayameya in the tent's
/// green, hemmed in gold, floating over the sections.
///
/// - The chosen section stands on a rosette that rises out of the strip, with its icon in colour;
///   the cloth swells to hold it. The others are cut from cream.
/// - Choosing another rolls the rosette there like a wheel, showing each icon it passes. A finger
///   can also slide it along the strip; it lands on the section under it.
/// - "Remove animations" moves it at once, with no roll.
/// - The buttons are a Material [NavigationBar], so screen readers hear "tab, 2 of 5, selected"
///   and labels always show. Like the system's own tab bar, the labels grow with the text size
///   only a little ([labelMaxScale]).
class TentNavigationBar extends StatefulWidget {
  const TentNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.haptics = const SystemHaptics(),
  });

  final List<TentDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// A light tick when a slide lands on another section.
  final Haptics haptics;

  /// The strip's own height, and how far the rosette's swell rises above it.
  static const height = 62.0;
  static const rise = 20.0;

  /// The most the labels grow with the system text size.
  static const labelMaxScale = 1.1;

  /// The rosette, for tests.
  @visibleForTesting
  static const rosetteKey = ValueKey('tent-nav-rosette');

  @override
  State<TentNavigationBar> createState() => _TentNavigationBarState();
}

class _TentNavigationBarState extends State<TentNavigationBar>
    with SingleTickerProviderStateMixin {
  /// Keeps the first and last sections clear of the strip's round ends.
  static const _ends = 15.0;
  static const _rosette = 26.0;

  /// The rosette's centre, in sections from the reading start (the right in Arabic).
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  bool _dragging = false;
  double _width = 0;

  int get _count => widget.destinations.length;
  double get _slot => (_width - 2 * _ends) / _count;

  /// Quick, with a small overshoot.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 260,
    ratio: 0.72,
  );

  @override
  void didUpdateWidget(TentNavigationBar old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex && !_dragging) {
      _rollTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _rollTo(int index) {
    if (context.reduceMotion) {
      _position.value = index.toDouble();
      return;
    }
    _position.animateWith(
      SpringSimulation(
        _spring,
        _position.value,
        index.toDouble(),
        _position.velocity,
        snapToEnd: true,
      ),
    );
  }

  /// The section position under a finger.
  double _positionAt(Offset local) {
    if (_width <= 0) return _position.value;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final from = (rtl ? _width - local.dx : local.dx) - _ends;
    return (from / _slot - 0.5).clamp(0.0, _count - 1.0);
  }

  void _dragStart(DragStartDetails details) {
    if (context.reduceMotion) return;
    _dragging = true;
    _position.stop();
    _position.value = _positionAt(details.localPosition);
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (_dragging) _position.value = _positionAt(details.localPosition);
  }

  void _dragEnd([DragEndDetails? _]) {
    if (!_dragging) return;
    _dragging = false;
    final index = _position.value.round();
    if (index != widget.selectedIndex) {
      widget.haptics.selection();
      widget.onDestinationSelected(index);
    }
    _rollTo(index);
  }

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final padding = MediaQuery.paddingOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left + AppSpacing.sm,
        0,
        padding.right + AppSpacing.sm,
        // Floats clear of the system's gesture line, which Android may report as no inset.
        math.max(padding.bottom, AppSpacing.lg),
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
            height: TentNavigationBar.height + TentNavigationBar.rise,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _width = constraints.maxWidth;
                double centre() {
                  final x = _ends + (_position.value + 0.5) * _slot;
                  return rtl ? _width - x : x;
                }

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _position,
                            builder: (context, _) => CustomPaint(
                              painter: _StripPainter(cloth, centre()),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: TentNavigationBar.height,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: _dragStart,
                        onHorizontalDragUpdate: _dragUpdate,
                        onHorizontalDragEnd: _dragEnd,
                        onHorizontalDragCancel: _dragEnd,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _ends,
                          ),
                          // NavigationBar adds the system's insets itself; the strip already
                          // sits clear of them.
                          child: MediaQuery.removePadding(
                            context: context,
                            removeBottom: true,
                            removeLeft: true,
                            removeRight: true,
                            child: _buttons(cloth),
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _position,
                      builder: (context, _) => Positioned(
                        left: centre() - _rosette,
                        top: 6,
                        child: _medallion(cloth, centre()),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// The rosette, turned as far as it has rolled, with the nearest section's icon upright on it.
  Widget _medallion(ClothColors cloth, double x) {
    final nearest = _position.value.round().clamp(0, _count - 1);
    final away = (_position.value - nearest).abs() * 2;
    return ExcludeSemantics(
      child: GestureDetector(
        key: TentNavigationBar.rosetteKey,
        behavior: HitTestBehavior.opaque,
        // The part above the strip belongs to the chosen section too.
        onTap: () => widget.onDestinationSelected(widget.selectedIndex),
        child: SizedBox.square(
          dimension: _rosette * 2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: x / _rosette,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size.square(_rosette * 2),
                    painter: _RosettePainter(cloth),
                  ),
                ),
              ),
              Transform.scale(
                scale: 1 - 0.45 * away.clamp(0.0, 1.0),
                child: ArtIcon(widget.destinations[nearest].glyph, size: 27),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons(ClothColors cloth) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: TentNavigationBar.labelMaxScale,
    child: NavigationBar(
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      height: TentNavigationBar.height,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelPadding: const EdgeInsets.only(top: 1),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: AppTextSize.meta - 2,
          height: 1.2,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? cloth.ochre
              : cloth.cream,
        ),
      ),
      destinations: [
        for (final (index, destination) in widget.destinations.indexed)
          NavigationDestination(
            // Sinks out of the way as the rosette arrives.
            icon: AnimatedBuilder(
              animation: _position,
              builder: (context, icon) {
                final near =
                    1 - (_position.value - index).abs().clamp(0.0, 1.0);
                return Opacity(opacity: 1 - near, child: icon);
              },
              child: ArtIcon(
                destination.glyph,
                size: 26,
                mono: cloth.cream.withValues(alpha: 0.88),
              ),
            ),
            label: destination.label,
          ),
      ],
    ),
  );
}

/// The strip: green cloth with a gold hem and a running stitch, swelling over the rosette at [x].
class _StripPainter extends CustomPainter {
  const _StripPainter(this.cloth, this.x);

  final ClothColors cloth;
  final double x;

  static const _corner = 26.0;
  static const _swell = 46.0;

  Path _outline(Size size) {
    const top = TentNavigationBar.rise;
    final w = size.width, h = size.height;
    // Near an end the corner gives way to the swell, so the two never cross.
    final left = (x - _swell).clamp(16.0, _corner);
    final right = (w - x - _swell).clamp(16.0, _corner);
    final from = math.max(x - _swell, left);
    final to = math.min(x + _swell, w - right);
    return Path()
      ..moveTo(0, h - _corner)
      ..lineTo(0, top + _corner)
      ..quadraticBezierTo(0, top, left, top)
      ..lineTo(from, top)
      ..cubicTo(from + (x - from) * 0.42, top, x - 27, 1, x, 1)
      ..cubicTo(x + 27, 1, to - (to - x) * 0.42, top, to, top)
      ..lineTo(w - right, top)
      ..quadraticBezierTo(w, top, w, top + _corner)
      ..lineTo(w, h - _corner)
      ..arcToPoint(
        Offset(w - _corner, h),
        radius: const Radius.circular(_corner),
      )
      ..lineTo(_corner, h)
      ..arcToPoint(
        Offset(0, h - _corner),
        radius: const Radius.circular(_corner),
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outline = _outline(size);
    canvas
      ..drawShadow(outline, const Color(0xFF000000), 7, false)
      ..patch(
        outline,
        cloth.ground,
        edge: cloth.ochre,
        edgeWidth: 1.6,
        stitch: cloth.ochre.withValues(alpha: 0.6),
      );
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.x != x || old.cloth != cloth;
}

/// The rosette: petals in the tent's colours round a cream heart.
class _RosettePainter extends CustomPainter {
  const _RosettePainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    Path disc(double radius) =>
        Path()..addOval(Rect.fromCircle(center: c, radius: radius));
    canvas.patch(disc(r), cloth.ochre);
    for (var i = 0; i < 16; i++) {
      final angle = i * math.pi / 8;
      canvas.drawPath(
        ClothCut.petal(c, angle, r * 0.55, r * 0.97, r * 0.155),
        Paint()..color = i.isEven ? cloth.madder : cloth.indigo,
      );
    }
    canvas
      ..drawPath(disc(r * 0.76), Paint()..color = cloth.ochre)
      ..drawPath(disc(r * 0.71), Paint()..color = cloth.cream);
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.cloth != cloth;
}
