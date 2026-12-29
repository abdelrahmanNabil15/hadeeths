import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// The lantern shapes sold in Cairo's streets before Ramadan.
enum FanousShape {
  /// Tall, six-sided, tapering down from a domed roof.
  classic,

  /// "Shaqqet el-battikh": round like a melon, a coloured pane between every two ribs.
  melon,

  /// A many-pointed star of glass.
  star,
}

/// A Ramadan lantern of brass and coloured glass. It hangs from its ring at the origin, is
/// centred on x = 0 and drawn in a [size] field; scale the canvas for other sizes.
abstract final class Fanous {
  static const size = Size(100, 176);

  /// Where the flame stands.
  static const flame = Offset(0, 90);

  static const amber = Color(0xFFFFB23E);
  static const ruby = Color(0xFFD8283A);
  static const emerald = Color(0xFF13915F);
  static const cobalt = Color(0xFF2A5FC4);

  static const _brass = [
    Color(0xFF5A3710),
    Color(0xFFB27A2A),
    Color(0xFFFBE7AE),
    Color(0xFFCF9A41),
    Color(0xFF8A5A1C),
    Color(0xFF52310D),
  ];
  static const _brassStops = [0.0, 0.2, 0.36, 0.56, 0.8, 1.0];
  static const _edge = Color(0xFF4A2C0B);

  /// [light] runs from 0 (out) to 1 (lit).
  static void paint(Canvas canvas, FanousShape shape, {double light = 1}) {
    switch (shape) {
      case FanousShape.classic:
        _classic(canvas, light);
      case FanousShape.melon:
        _melon(canvas, light);
      case FanousShape.star:
        _star(canvas, light);
    }
  }

  /// The warm light around a lit lantern, to lie behind it.
  static void paintGlow(
    Canvas canvas,
    Offset centre,
    double radius, {
    double strength = 1,
    Color color = amber,
  }) => canvas.drawCircle(
    centre,
    radius,
    Paint()
      ..shader = ui.Gradient.radial(
        centre,
        radius,
        [
          color.withValues(alpha: 0.55 * strength),
          color.withValues(alpha: 0.24 * strength),
          color.withValues(alpha: 0.07 * strength),
          color.withValues(alpha: 0),
        ],
        const [0, 0.3, 0.62, 1],
      ),
  );

  static Paint _metal(double half, {double shade = 0}) => Paint()
    ..shader = ui.Gradient.linear(Offset(-half, 0), Offset(half, 0), [
      for (final c in _brass) Color.lerp(c, Colors.black, shade)!,
    ], _brassStops);

  static void _brassPiece(
    Canvas canvas,
    Path path,
    double half, {
    double shade = 0,
  }) => canvas
    ..drawPath(path, _metal(half, shade: shade))
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = _edge.withValues(alpha: 0.8),
    );

  static void _band(Canvas canvas, double y, double h, double half) {
    _brassPiece(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-half, y, half, y + h),
          Radius.circular(h / 2.6),
        ),
      ),
      half,
    );
    canvas.drawLine(
      Offset(-half + 2, y + h * 0.3),
      Offset(half - 2, y + h * 0.3),
      Paint()
        ..color = const Color(0x66FFF6D8)
        ..strokeWidth = 0.8,
    );
  }

  static void _ring(Canvas canvas) {
    canvas
      ..drawCircle(
        const Offset(0, 5.5),
        4.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..shader = ui.Gradient.linear(
            const Offset(-5, 0),
            const Offset(5, 10),
            const [Color(0xFFF7DE9C), Color(0xFF8A5A1C)],
          ),
      )
      ..drawCircle(const Offset(0, 13), 3.4, _metal(3.4));
  }

  /// One pane of glass. Lit, it is brightest near the flame; out, it is deep and catches the sky.
  static void _glass(Canvas canvas, Path path, Color color, double light) {
    final box = path.getBounds();
    final dark = Color.lerp(color, const Color(0xFF0C1016), 0.45)!;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(box.topLeft, box.bottomRight, [
          Color.lerp(color, Colors.white, 0.22)!.withValues(alpha: 0.92),
          dark.withValues(alpha: 0.95),
        ]),
    );
    if (light > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.radial(
            flame,
            46,
            [
              const Color(0xFFFFF6D6).withValues(alpha: light),
              Color.lerp(
                color,
                const Color(0xFFFFE08A),
                0.62,
              )!.withValues(alpha: light),
              Color.lerp(color, amber, 0.18)!.withValues(alpha: light),
              Color.lerp(color, Colors.black, 0.12)!.withValues(alpha: light),
            ],
            const [0, 0.24, 0.62, 1],
          ),
      );
    }
    // The sky on the glass, across its upper corner.
    canvas
      ..save()
      ..clipPath(path)
      ..drawPath(
        Path()..addPolygon([
          box.topLeft,
          box.topLeft + Offset(box.width * 0.55, 0),
          box.topLeft + Offset(0, box.height * 0.7),
        ], true),
        Paint()..color = Color.fromRGBO(255, 255, 255, 0.2 - 0.1 * light),
      )
      ..restore()
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = const Color(0xFFDCAA52),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.4
          ..color = _edge,
      );
  }

  static void _tassel(Canvas canvas, double top) {
    final thread = Paint()
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(0, top + 2), 3, _metal(3));
    for (var i = -3; i <= 3; i++) {
      thread.color = i.isEven
          ? const Color(0xFFB52634)
          : const Color(0xFFE0566A);
      canvas.drawLine(
        Offset(i * 0.6, top + 5),
        Offset(i * 1.25, top + 19 - i.abs() * 0.6),
        thread,
      );
    }
    canvas.drawRect(Rect.fromLTRB(-2.6, top + 5, 2.6, top + 7.4), _metal(2.6));
  }

  static void _classic(Canvas canvas, double light) {
    _ring(canvas);
    // An onion dome, a pierced gallery, and a roof sweeping out to the eaves.
    _brassPiece(
      canvas,
      Path()
        ..moveTo(0, 14)
        ..cubicTo(3, 20, 19, 21, 18, 31)
        ..cubicTo(17.6, 34, 16, 35, 15, 36)
        ..lineTo(-15, 36)
        ..cubicTo(-16, 35, -17.6, 34, -18, 31)
        ..cubicTo(-19, 21, -3, 20, 0, 14)
        ..close(),
      18,
    );
    final rib = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = _edge.withValues(alpha: 0.55);
    for (final x in [-9.0, 0.0, 9.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, 15)
          ..quadraticBezierTo(x * 1.25, 22, x, 36),
        rib,
      );
    }
    _band(canvas, 35.5, 8, 19);
    for (var i = -3; i <= 3; i++) {
      canvas.drawCircle(
        Offset(i * 5.2, 39.8),
        1.5,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF2B1905),
            const Color(0xFFFFE9A8),
            light,
          )!,
      );
    }
    _brassPiece(
      canvas,
      Path()
        ..moveTo(-18, 43)
        ..quadraticBezierTo(-21, 54, -41, 58)
        ..lineTo(41, 58)
        ..quadraticBezierTo(21, 54, 18, 43)
        ..close(),
      41,
      shade: 0.08,
    );
    for (final (top, foot) in [(-7.0, -17.0), (7.0, 17.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(top, 43)
          ..quadraticBezierTo(top * 1.3, 54, foot, 58),
        rib,
      );
    }
    _band(canvas, 57, 6, 42.5);

    // The body, a face in front and one turned away at each side.
    const top = 63.0, foot = 122.0, wide = 37.5, narrow = 28.5;
    double half(double y) => wide + (narrow - wide) * (y - top) / (foot - top);
    _brassPiece(
      canvas,
      Path()..addPolygon(const [
        Offset(-wide, top),
        Offset(wide, top),
        Offset(narrow, foot),
        Offset(-narrow, foot),
      ], true),
      wide,
      shade: 0.18,
    );
    Offset at(double x, double y) => Offset(half(y) * x, y);
    Path pane(double l, double r) => Path()
      ..moveTo(at(l, 117).dx, 117)
      ..lineTo(at(l, 80).dx, 80)
      ..quadraticBezierTo(at(l, 70).dx, 71, at((l + r) / 2, 67).dx, 66.5)
      ..quadraticBezierTo(at(r, 70).dx, 71, at(r, 80).dx, 80)
      ..lineTo(at(r, 117).dx, 117)
      ..close();
    _glass(canvas, pane(-0.93, -0.55), emerald, light * 0.92);
    _glass(canvas, pane(0.55, 0.93), cobalt, light * 0.92);
    final front = pane(-0.46, 0.46);
    _glass(canvas, front, ruby, light);
    // A brass star over the front pane, amber glass at its heart.
    canvas
      ..save()
      ..clipPath(front);
    final bars = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = Color.lerp(_brass[3], const Color(0xFF7A4A12), light * 0.6)!;
    const c = Offset(0, 94);
    final heart = _starPath(c, 8, 13.5, 9.8, 0);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * 13.5,
        c + Offset(math.cos(a), math.sin(a)) * 40,
        bars,
      );
    }
    canvas.restore();
    _glass(canvas, heart, amber, light);
    // The posts between the faces.
    for (final x in [-0.505, 0.505]) {
      canvas.drawLine(
        at(x, 64),
        at(x, 121),
        Paint()
          ..color = const Color(0xFFF1CE82)
          ..strokeWidth = 1.7,
      );
    }
    _band(canvas, 120.5, 6, 33);
    _brassPiece(
      canvas,
      Path()
        ..moveTo(-29, 126.5)
        ..quadraticBezierTo(-23, 141, -7, 145)
        ..lineTo(7, 145)
        ..quadraticBezierTo(23, 141, 29, 126.5)
        ..close(),
      29,
      shade: 0.12,
    );
    _tassel(canvas, 146);
  }

  static void _melon(Canvas canvas, double light) {
    _ring(canvas);
    _brassPiece(
      canvas,
      Path()
        ..moveTo(0, 14)
        ..cubicTo(4, 22, 15, 24, 15, 34)
        ..quadraticBezierTo(17, 41, 23, 45)
        ..lineTo(-23, 45)
        ..quadraticBezierTo(-17, 41, -15, 34)
        ..cubicTo(-15, 24, -4, 22, 0, 14)
        ..close(),
      23,
    );
    _band(canvas, 44, 5.5, 24);
    const c = Offset(0, 88), rx = 45.0, ry = 43.0;
    final ball = Path()
      ..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2));
    canvas
      ..save()
      ..clipPath(ball)
      ..clipRect(const Rect.fromLTRB(-50, 49, 50, 127));
    const at = [-1.0, -0.77, -0.32, 0.32, 0.77, 1.0];
    const glass = [cobalt, amber, ruby, emerald, amber];
    Path meridian(double from, double to) => Path()
      ..moveTo(0, c.dy - ry)
      ..cubicTo(
        rx * from * 1.33,
        c.dy - ry,
        rx * from * 1.33,
        c.dy + ry,
        0,
        c.dy + ry,
      )
      ..cubicTo(
        rx * to * 1.33,
        c.dy + ry,
        rx * to * 1.33,
        c.dy - ry,
        0,
        c.dy - ry,
      )
      ..close();
    for (var i = 0; i < glass.length; i++) {
      _glass(canvas, meridian(at[i], at[i + 1]), glass[i], light);
    }
    canvas.restore();
    // Two belts, curving with the ball, and small stars sewn between them.
    for (final (y, w) in [(74.0, 0.945), (102.0, 0.945)]) {
      canvas.drawPath(
        Path()
          ..moveTo(-rx * w, y)
          ..quadraticBezierTo(0, y + 7, rx * w, y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..shader = _metal(rx).shader,
      );
    }
    for (final (x, r) in [(-22.0, 3.6), (0.0, 5.0), (22.0, 3.6)]) {
      canvas.drawPath(
        _starPath(Offset(x, 91 - x.abs() * 0.05), 8, r, r * 0.52, 0),
        Paint()..color = const Color(0xFFF6DB95),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
      Paint()
        ..shader = ui.Gradient.radial(
          c.translate(-13, -15),
          62,
          [
            const Color(0x38FFFFFF),
            const Color(0x00FFFFFF),
            Color.fromRGBO(0, 0, 0, 0.5 - 0.28 * light),
          ],
          const [0, 0.4, 1],
        ),
    );
    _band(canvas, 126, 5.5, 24);
    _brassPiece(
      canvas,
      Path()
        ..moveTo(-20, 131)
        ..quadraticBezierTo(-15, 142, -5, 145)
        ..lineTo(5, 145)
        ..quadraticBezierTo(15, 142, 20, 131)
        ..close(),
      20,
    );
    _tassel(canvas, 146);
  }

  static void _star(Canvas canvas, double light) {
    _ring(canvas);
    canvas.drawRect(const Rect.fromLTRB(-1.2, 15, 1.2, 46), _metal(1.2));
    const c = Offset(0, 90);
    const points = 8;
    const outer = 47.0, inner = 24.0;
    Offset polar(double r, double a) =>
        c + Offset(math.cos(a), math.sin(a)) * r;
    const step = math.pi / points;
    for (var i = 0; i < points * 2; i++) {
      // Two facets for each point, the one turned to the left brighter.
      final tip = (i ~/ 2) * 2 * step - math.pi / 2;
      final side = i.isEven ? -step : step;
      final color = (i ~/ 2).isEven ? ruby : cobalt;
      final facet = Path()
        ..addPolygon([c, polar(inner, tip + side), polar(outer, tip)], true);
      _glass(
        canvas,
        facet,
        i.isEven ? color : Color.lerp(color, Colors.black, 0.28)!,
        light,
      );
    }
    _glass(canvas, _starPath(c, points, 19, 14.5, step), amber, light);
    canvas.drawPath(
      _starPath(c, points, 8, 4.4, 0),
      Paint()..color = const Color(0xFFFBE7AE),
    );
    for (var i = 0; i < points; i++) {
      canvas.drawCircle(
        polar(outer, i * 2 * step - math.pi / 2),
        2.3,
        _metal(50),
      );
    }
    _tassel(canvas, 139);
  }

  static Path _starPath(
    Offset c,
    int points,
    double r,
    double inner,
    double turn,
  ) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + turn + i * math.pi / points;
      final at = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : inner);
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    return path..close();
  }
}
