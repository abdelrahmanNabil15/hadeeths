import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A night sky for the top of the preparation hub: stars, a crescent and hanging lanterns.
/// Drawn, not animated, so it costs nothing while the screen is open.
class RamadanNightHero extends StatelessWidget {
  const RamadanNightHero({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.expand(
      child: CustomPaint(painter: _NightPainter(Directionality.of(context))),
    ),
  );
}

class _NightPainter extends CustomPainter {
  const _NightPainter(this.direction);

  final TextDirection direction;

  static const _gold = Color(0xFFE9C96F);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B1230), Color(0xFF241F55), Color(0xFF5B3F73)],
        ).createShader(rect),
    );
    // Stars: a fixed pattern so the sky never changes between frames.
    final random = math.Random(7);
    final star = Paint()..color = Colors.white;
    for (var i = 0; i < 46; i++) {
      final p = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height * 0.75,
      );
      star.color = Colors.white.withValues(
        alpha: 0.25 + random.nextDouble() * 0.6,
      );
      canvas.drawCircle(p, 0.6 + random.nextDouble() * 1.1, star);
    }
    final rtl = direction == TextDirection.rtl;
    // Crescent on the side opposite the title.
    final cx = rtl ? size.width * 0.27 : size.width * 0.73;
    final cy = size.height * 0.4;
    canvas.drawCircle(
      Offset(cx, cy),
      74,
      Paint()
        ..shader = RadialGradient(
          colors: [_gold.withValues(alpha: 0.28), _gold.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 74)),
    );
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: 34)),
      Path()..addOval(
        Rect.fromCircle(
          center: Offset(cx + (rtl ? -15 : 15), cy - 8),
          radius: 29,
        ),
      ),
    );
    canvas.drawPath(moon, Paint()..color = const Color(0xFFF6E3A8));
    // Lanterns on thin cords.
    final left = rtl ? size.width - 36 : 36.0;
    final dir = rtl ? -1.0 : 1.0;
    _lantern(canvas, Offset(left, 0), 120, 17);
    _lantern(canvas, Offset(left + dir * 52, 0), 168, 17);
    _lantern(canvas, Offset(left + dir * 96, 0), 80, 12);
  }

  void _lantern(Canvas canvas, Offset top, double drop, double half) {
    final cord = Paint()
      ..color = _gold.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    canvas.drawLine(top, top + Offset(0, drop), cord);
    final c = top + Offset(0, drop);
    canvas.drawCircle(
      c + Offset(0, half * 1.4),
      half * 2.1,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _gold.withValues(alpha: 0.3),
                _gold.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: c + Offset(0, half * 1.4),
                radius: half * 2.1,
              ),
            ),
    );
    final body = Path()
      ..moveTo(c.dx - half * 0.55, c.dy)
      ..lineTo(c.dx + half * 0.55, c.dy)
      ..lineTo(c.dx + half, c.dy + half * 0.9)
      ..lineTo(c.dx + half, c.dy + half * 2.0)
      ..lineTo(c.dx - half, c.dy + half * 2.0)
      ..lineTo(c.dx - half, c.dy + half * 0.9)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF2D88B), Color(0xFFB9791B)],
            ).createShader(
              Rect.fromCenter(center: c, width: half * 2, height: half * 4),
            ),
    );
    final rib = Paint()
      ..color = const Color(0xFF6B470A).withValues(alpha: 0.5)
      ..strokeWidth = 1;
    canvas.drawLine(c + Offset(0, 2), c + Offset(0, half * 2), rib);
    canvas.drawLine(
      c + Offset(-half * 0.5, 2),
      c + Offset(-half * 0.5, half * 2),
      rib,
    );
    canvas.drawLine(
      c + Offset(half * 0.5, 2),
      c + Offset(half * 0.5, half * 2),
      rib,
    );
    canvas.drawRect(
      Rect.fromLTWH(c.dx - half * 1.1, c.dy + half * 2.0, half * 2.2, 3.5),
      Paint()..color = const Color(0xFFB9791B),
    );
  }

  @override
  bool shouldRepaint(_NightPainter old) => old.direction != direction;
}
