import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// Khayameya: Egyptian tent appliqué, drawn the way it is made. Every shape is a [patch], a piece
/// of cloth with a turned pale edge, lying a hair above the ground and held by running stitches.
/// Decoration only: static, and hidden from screen readers.
extension KhayameyaCanvas on Canvas {
  /// One sewn piece: its small shadow, its [edge], its face and the stitches just inside it.
  void patch(
    Path path,
    Color color, {
    Color? edge,
    double edgeWidth = 1.6,
    Color? stitch,
  }) {
    drawPath(
      path.shift(const Offset(0, 1.4)),
      Paint()..color = const Color(0x40000000),
    );
    drawPath(path, Paint()..color = color);
    if (stitch != null) {
      // Clipped to the piece, a wide dashed line shows only its inner half.
      save();
      clipPath(path);
      stitches(path, stitch, width: edgeWidth * 2 + 2.6);
      restore();
    }
    if (edge != null) {
      drawPath(
        path,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = edgeWidth,
      );
    }
  }

  /// A running stitch along [path].
  void stitches(
    Path path,
    Color color, {
    double width = 1,
    double dash = 2.6,
    double gap = 2.4,
  }) {
    final sewn = Path();
    for (final metric in path.computeMetrics()) {
      // Whole stitches only, so a closed seam has no short one where it meets itself.
      final count = math.max(1, (metric.length / (dash + gap)).round());
      final step = metric.length / count;
      for (var i = 0; i < count; i++) {
        sewn.addPath(
          metric.extractPath(i * step, i * step + step * dash / (dash + gap)),
          Offset.zero,
        );
      }
    }
    drawPath(
      sewn,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  /// The weave of the cotton: a fine grid over everything sewn on it.
  void weave(Rect rect, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.5;
    final lines = Path();
    for (var y = rect.top; y < rect.bottom; y += 2.5) {
      lines
        ..moveTo(rect.left, y)
        ..lineTo(rect.right, y);
    }
    for (var x = rect.left; x < rect.right; x += 2.5) {
      lines
        ..moveTo(x, rect.top)
        ..lineTo(x, rect.bottom);
    }
    drawPath(lines, paint..style = PaintingStyle.stroke);
  }
}

/// Shapes cut from cloth. The radial ones point outward from [c] along [angle].
abstract final class ClothCut {
  static Offset polar(Offset c, double r, double angle) =>
      c + Offset(math.cos(angle) * r, math.sin(angle) * r);

  /// A pointed petal from radius [r0] to [r1], widest ([half] to each side) at [belly] of its length.
  static Path petal(
    Offset c,
    double angle,
    double r0,
    double r1,
    double half, {
    double belly = 0.42,
  }) {
    final u = Offset(math.cos(angle), math.sin(angle));
    final v = Offset(-u.dy, u.dx);
    final len = r1 - r0;
    Offset at(double along, double side) =>
        c + u * (r0 + len * along) + v * side;
    final a = at(0, 0), b = at(1, 0);
    final path = Path()..moveTo(a.dx, a.dy);
    void curve(double side) {
      final p1 = at(belly * 0.35, side), p2 = at(belly * 0.55, side);
      final m = at(belly, side);
      final q1 = at(belly + (1 - belly) * 0.45, side);
      final q2 = at(belly + (1 - belly) * 0.72, side * 0.28);
      if (side > 0) {
        path
          ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, m.dx, m.dy)
          ..cubicTo(q1.dx, q1.dy, q2.dx, q2.dy, b.dx, b.dy);
      } else {
        path
          ..cubicTo(q2.dx, q2.dy, q1.dx, q1.dy, m.dx, m.dy)
          ..cubicTo(p2.dx, p2.dy, p1.dx, p1.dy, a.dx, a.dy);
      }
    }

    curve(half);
    curve(-half);
    return path..close();
  }

  static Path diamond(Offset c, double angle, double long, double short) {
    final u = Offset(math.cos(angle), math.sin(angle));
    final v = Offset(-u.dy, u.dx);
    return Path()..addPolygon([
      c + u * long,
      c + v * short,
      c - u * long,
      c - v * short,
    ], true);
  }

  /// A star of [points] points between radii [outer] and [inner].
  static Path star(
    Offset c,
    int points,
    double outer,
    double inner, {
    double turn = -math.pi / 2,
  }) => Path()
    ..addPolygon([
      for (var i = 0; i < points * 2; i++)
        polar(c, i.isEven ? outer : inner, turn + i * math.pi / points),
    ], true);

  static Path ring(Offset c, double r0, double r1) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: c, radius: r1))
    ..addOval(Rect.fromCircle(center: c, radius: r0));

  static Path wedge(Offset c, double from, double to, double r0, double r1) =>
      Path()
        ..arcTo(Rect.fromCircle(center: c, radius: r1), from, to - from, true)
        ..arcTo(Rect.fromCircle(center: c, radius: r0), to, from - to, false)
        ..close();
}

/// A strip of emerald cloth across the whole width, sewn down along both edges.
class ClothBand extends StatelessWidget {
  const ClothBand({super.key, required this.child});

  final Widget child;

  /// The sewn edge above and below the child.
  static const edge = 16.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BandPainter(ClothColors.of(context)),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: edge),
      child: child,
    ),
  );
}

class _BandPainter extends CustomPainter {
  const _BandPainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x30000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..save()
      ..clipRect(rect)
      ..drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: 1.1,
            colors: [cloth.groundLight, cloth.ground],
          ).createShader(rect),
      )
      ..weave(rect, const Color(0x0D000000));
    // A saw-tooth of madder with an ochre cord, the same on both edges.
    final teeth = (size.width / 16).round();
    final w = size.width / teeth;
    for (final (y, dir) in [(0.0, 1.0), (size.height, -1.0)]) {
      final saw = Path()..moveTo(0, y);
      for (var i = 0; i < teeth; i++) {
        saw
          ..lineTo(i * w, y + dir * 5)
          ..lineTo((i + 0.5) * w, y + dir * 12)
          ..lineTo((i + 1) * w, y + dir * 5);
      }
      saw
        ..lineTo(size.width, y)
        ..close();
      canvas
        ..patch(saw, cloth.madder, edge: cloth.cream, edgeWidth: 1.2)
        ..drawRect(
          Rect.fromLTWH(0, dir > 0 ? 0 : size.height - 3, size.width, 3),
          Paint()..color = cloth.ochre,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.cloth != cloth;
}

/// Progress as sewing: one stitch for each step, the done ones in coloured thread.
class StitchProgress extends StatelessWidget {
  const StitchProgress({
    super.key,
    required this.done,
    required this.total,
    this.onCloth = false,
  });

  final int done;
  final int total;

  /// On the tent's emerald instead of the page.
  final bool onCloth;

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: 12,
        width: double.infinity,
        child: CustomPaint(
          painter: _StitchPainter(
            done: done,
            total: total,
            sewn: onCloth ? cloth.ochre : cloth.thread,
            empty: onCloth
                ? cloth.cream.withValues(alpha: 0.32)
                : cloth.threadEmpty,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _StitchPainter extends CustomPainter {
  const _StitchPainter({
    required this.done,
    required this.total,
    required this.sewn,
    required this.empty,
    required this.rtl,
  });

  final int done;
  final int total;
  final Color sewn;
  final Color empty;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final step = math.min(size.width / total, 34.0);
    final length = step * 0.62;
    final y = size.height / 2;
    for (var i = 0; i < total; i++) {
      final isDone = i < done;
      final start = step * i + (step - length) / 2;
      // Hand sewn: each stitch leans a little.
      final lean = isDone ? 1.3 : 0.0;
      double x(double v) => rtl ? size.width - v : v;
      canvas.drawLine(
        Offset(x(start), y + lean),
        Offset(x(start + length), y - lean),
        Paint()
          ..color = isDone ? sewn : empty
          ..strokeCap = StrokeCap.round
          ..strokeWidth = isDone ? 3.6 : 2,
      );
    }
  }

  @override
  bool shouldRepaint(_StitchPainter old) =>
      old.done != done ||
      old.total != total ||
      old.sewn != sewn ||
      old.empty != empty ||
      old.rtl != rtl;
}

/// A line of stitches just inside the edge of a rounded piece of cloth.
class SewnEdgePainter extends CustomPainter {
  const SewnEdgePainter({
    required this.color,
    required this.radius,
    this.inset = 5,
  });

  final Color color;
  final double radius;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) => canvas.stitches(
    Path()..addRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(inset),
        Radius.circular(radius),
      ),
    ),
    color,
    width: 1.3,
    dash: 4.5,
    gap: 3.5,
  );

  @override
  bool shouldRepaint(SewnEdgePainter old) =>
      old.color != color || old.radius != radius || old.inset != inset;
}

/// A seam between two sections of the page.
class ClothSeam extends StatelessWidget {
  const ClothSeam({super.key, this.space = AppSpacing.xl});

  /// The height it takes, the line in the middle.
  final double space;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: space,
      width: double.infinity,
      child: CustomPaint(
        painter: _SeamPainter(ClothColors.of(context).threadEmpty),
      ),
    ),
  );
}

class _SeamPainter extends CustomPainter {
  const _SeamPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.stitches(
    Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2),
    color,
    width: 1.4,
    dash: 6,
    gap: 5,
  );

  @override
  bool shouldRepaint(_SeamPainter old) => old.color != color;
}

/// A small sewn star, an ornament.
class ClothStar extends StatelessWidget {
  const ClothStar({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _TickPainter(
        cloth: ClothColors.of(context),
        outline: const Color(0x00000000),
        done: 1,
        check: false,
      ),
    ),
  );
}

/// A mark to sew: a chalk ring until it is done, then a star patch with a check on it.
class ClothTick extends StatelessWidget {
  const ClothTick({
    super.key,
    required this.done,
    this.size = 48,
    this.ring,
    this.child,
  });

  final bool done;
  final double size;

  /// The ring's colour; a quiet grey without it.
  final Color? ring;

  /// Shown inside the ring while not done.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: done ? 1 : 0),
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.enter,
        builder: (context, value, child) => CustomPaint(
          painter: _TickPainter(
            cloth: cloth,
            outline: ring ?? scheme.outline,
            done: value,
          ),
          child: child,
        ),
        child: done || child == null ? null : Center(child: child),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter({
    required this.cloth,
    required this.outline,
    required this.done,
    this.check = true,
  });

  final ClothColors cloth;
  final Color outline;
  final double done;
  final bool check;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    if (done < 1) {
      canvas.stitches(
        Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.86)),
        outline.withValues(alpha: outline.a * (1 - done)),
        width: 1.8,
        dash: 4,
        gap: 3.4,
      );
    }
    if (done <= 0) return;
    final s = r * (0.6 + 0.4 * done);
    canvas
      ..patch(ClothCut.star(c, 8, s, s * 0.76), cloth.ochre)
      ..patch(
        ClothCut.star(c, 8, s * 0.8, s * 0.6),
        check ? cloth.leaf : cloth.madder,
        edge: cloth.cream,
        edgeWidth: r * 0.05,
      );
    if (!check) return;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - s * 0.26, c.dy + s * 0.02)
        ..lineTo(c.dx - s * 0.06, c.dy + s * 0.22)
        ..lineTo(c.dx + s * 0.3, c.dy - s * 0.2),
      Paint()
        ..color = cloth.cream.withValues(alpha: done)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s * 0.13,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.done != done || old.cloth != cloth || old.outline != outline;
}
