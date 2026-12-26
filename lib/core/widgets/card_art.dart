import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/widgets/fanous.dart';

/// What the picture cards (greetings, verses) are drawn with, on a field 360 wide.
abstract final class CardArt {
  static const gold = [
    Color(0xFFFFF3C8),
    Color(0xFFF3CC72),
    Color(0xFFD59B3A),
    Color(0xFFF7DE98),
  ];
  static const cream = Color(0xFFFFF7E4);

  static Path star(
    Offset c,
    int points,
    double r,
    double inner, [
    double turn = 0,
  ]) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + turn + i * math.pi / points;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : inner);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static void fill(Canvas canvas, Size size, List<Color> colors) =>
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            colors,
            [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
          ),
      );

  /// A lantern [width] wide hanging from the top edge at [x], its ring at [y].
  static void hang(
    Canvas canvas,
    FanousShape shape,
    double x,
    double y,
    double width, {
    double from = 0,
    double glow = 1,
    double tilt = 0,
  }) {
    final scale = width / Fanous.size.width;
    canvas
      ..save()
      ..translate(x, from)
      ..rotate(tilt)
      ..drawLine(
        Offset.zero,
        Offset(0, y - from + 2 * scale),
        Paint()
          ..color = const Color(0xFFDDB468)
          ..strokeWidth = math.max(1, 1.5 * scale),
      )
      ..translate(0, y - from)
      ..scale(scale);
    if (glow > 0) {
      Fanous.paintGlow(canvas, Fanous.flame, 140, strength: glow);
    }
    Fanous.paint(canvas, shape);
    canvas.restore();
  }

  static void stars(Canvas canvas, Size size, double to, {int seed = 3}) {
    final r = math.Random(seed);
    for (var i = 0; i < 90; i++) {
      final c = Offset(r.nextDouble() * size.width, r.nextDouble() * to);
      final big = r.nextDouble();
      canvas.drawCircle(
        c,
        big > 0.93 ? 1.3 : 0.6 + big * 0.4,
        Paint()
          ..color = const Color(
            0xFFFFF4DC,
          ).withValues(alpha: 0.3 + r.nextDouble() * 0.6),
      );
      // Clear of the words in the middle.
      if (big > 0.9 && (c.dx < 44 || c.dx > 316)) {
        canvas.drawPath(
          star(c, 4, 6, 0.9),
          Paint()..color = const Color(0xCCFFF1CC),
        );
      }
    }
  }

  static Path moonPath(Offset c, double r, {double tilt = 0.55}) =>
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        Path()..addOval(
          Rect.fromCircle(
            center: c + Offset(math.cos(-tilt), math.sin(-tilt)) * r * 0.4,
            radius: r * 0.8,
          ),
        ),
      );

  /// A crescent of beaten gold, lit from the upper left.
  static void goldMoon(Canvas canvas, Offset c, double r) {
    final moon = moonPath(c, r);
    final box = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawPath(
        moon.shift(Offset(r * 0.04, r * 0.09)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.1),
      )
      ..drawPath(
        moon,
        Paint()
          ..shader = ui.Gradient.linear(
            box.topLeft,
            box.bottomRight,
            const [
              Color(0xFFFFF6CF),
              Color(0xFFF2C966),
              Color(0xFFB67A22),
              Color(0xFFF6DA8E),
              Color(0xFFA36A1B),
            ],
            const [0, 0.28, 0.58, 0.78, 1],
          ),
      )
      ..save()
      ..clipPath(moon)
      ..drawCircle(
        c + Offset(r * 0.03, r * 0.03),
        r * 0.965,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.035
          ..color = const Color(0xB3FFF7D9),
      )
      ..restore();
  }

  /// Interlaced eight-point stars, line only.
  static void lattice(Canvas canvas, Size size, double cell, Color color) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = color;
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        final c = Offset(x, y);
        canvas
          ..drawPath(star(c, 8, cell * 0.36, cell * 0.275, math.pi / 8), line)
          ..drawPath(
            star(c + Offset(cell / 2, cell / 2), 4, cell * 0.36, cell * 0.15),
            line,
          );
      }
    }
  }

  /// Gold leaf for fine lines, its shine running across [box].
  static Paint foil(Rect box) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..shader = ui.Gradient.linear(
      box.topLeft,
      box.bottomRight,
      const [
        Color(0xFFB8872F),
        Color(0xFFE9C878),
        Color(0xFF9C6C1E),
        Color(0xFFDDB65F),
        Color(0xFFA87622),
      ],
      const [0, 0.3, 0.5, 0.75, 1],
    );

  /// A great star rosette in lines of [foil].
  static void rosette(Canvas canvas, Paint foil, Offset c, double r) {
    for (final (points, k) in [(16, 1.0), (16, 0.8), (16, 0.58), (8, 0.36)]) {
      canvas
        ..drawPath(CardArt.star(c, points, r * k, r * k * 0.84), foil)
        ..drawPath(
          CardArt.star(c, points, r * k, r * k * 0.84, math.pi / points),
          foil,
        );
    }
    for (var i = 0; i < 32; i++) {
      final a = i * math.pi / 16;
      final u = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + u * r * 0.38, c + u * r * 0.56, foil);
      canvas.drawCircle(c + u * r * 1.06, 1.6, foil);
    }
  }

  /// Lines of light turning around [c].
  static void lightRing(Canvas canvas, Offset c, double r) {
    const n = 40;
    final petals = Path();
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      Offset p(double k, double turn) =>
          c + Offset(math.cos(a + turn), math.sin(a + turn)) * r * k;
      petals
        ..moveTo(p(0.69, 0).dx, p(0.69, 0).dy)
        ..cubicTo(
          p(0.86, 0.34).dx,
          p(0.86, 0.34).dy,
          p(1.06, 0.3).dx,
          p(1.06, 0.3).dy,
          p(1.0, 0.62).dx,
          p(1.0, 0.62).dy,
        )
        ..moveTo(p(0.69, 0).dx, p(0.69, 0).dy)
        ..cubicTo(
          p(0.86, -0.34).dx,
          p(0.86, -0.34).dy,
          p(1.06, -0.3).dx,
          p(1.06, -0.3).dy,
          p(1.0, -0.62).dx,
          p(1.0, -0.62).dy,
        );
    }
    final shine = ui.Gradient.sweep(
      c,
      const [
        Color(0xFFFFF1C4),
        Color(0xFFE39A3A),
        Color(0xFF7A4616),
        Color(0xFFF7D184),
        Color(0xFFB8702A),
        Color(0xFFFFF1C4),
      ],
      const [0, 0.2, 0.42, 0.6, 0.82, 1],
    );
    for (final (width, blur) in [(3.0, 7.0), (1.6, 2.0), (0.7, 0.0)]) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = shine;
      if (blur > 0) line.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas
        ..drawPath(petals, line)
        ..drawCircle(c, r * 0.685, line)
        ..drawCircle(c, r * 1.01, line);
    }
    // One bright point, where the turning light is.
    final spark = c + Offset(math.cos(-0.95), math.sin(-0.95)) * r * 1.01;
    Fanous.paintGlow(canvas, spark, 42, strength: 1.6, color: cream);
    canvas.drawPath(star(spark, 4, 20, 1.4), Paint()..color = Colors.white);
  }
}
