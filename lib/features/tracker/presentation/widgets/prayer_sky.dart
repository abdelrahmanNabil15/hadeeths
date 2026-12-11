import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';

/// The sky as it is now: a dawn before sunrise, a bright blue at midday, gold in the afternoon,
/// a sunset at Maghrib and a starry night after Isha. Each is deep enough that white text on it
/// stays above 5:1 everywhere.
enum SkyPhase {
  dawn([Color(0xFF141E46), Color(0xFF3A3B7E), Color(0xFF7E4C7C)]),
  morning([Color(0xFF17527F), Color(0xFF256E9F), Color(0xFF9C5E3A)]),
  noon([Color(0xFF0D4677), Color(0xFF185F94), Color(0xFF2373A6)]),
  afternoon([Color(0xFF1A4F78), Color(0xFF5E5A44), Color(0xFF99611F)]),
  sunset([Color(0xFF251C4C), Color(0xFF6E3459), Color(0xFFAE4F2C)]),
  night([Color(0xFF060B1C), Color(0xFF0E1834), Color(0xFF1A2850)]);

  const SkyPhase(this.colors);

  /// From the top of the sky to the horizon.
  final List<Color> colors;

  Color get top => colors.first;

  /// The sky for the prayer whose time it is; by the clock alone when the times are not known.
  static SkyPhase of({Prayer? current, required int hour}) {
    if (current != null) {
      return switch (current) {
        Prayer.fajr => dawn,
        Prayer.sunrise => morning,
        Prayer.dhuhr => noon,
        Prayer.asr => afternoon,
        Prayer.maghrib => sunset,
        Prayer.isha => night,
      };
    }
    if (hour >= 4 && hour < 6) return dawn;
    if (hour >= 6 && hour < 11) return morning;
    if (hour >= 11 && hour < 15) return noon;
    if (hour >= 15 && hour < 17) return afternoon;
    if (hour >= 17 && hour < 19) return sunset;
    return night;
  }
}

/// Paints [phase]: the gradient, the sun or the moon where they would be, stars at night, and a
/// mosque's outline on the horizon.
class PrayerSky extends StatelessWidget {
  const PrayerSky({super.key, required this.phase});

  final SkyPhase phase;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: phase.colors,
          stops: const [0, 0.6, 1],
        ),
      ),
      child: CustomPaint(
        painter: _SkyPainter(
          phase: phase,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter({required this.phase, required this.rtl});

  final SkyPhase phase;

  /// The sun and moon sit on the trailing side, away from where the words start.
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x, double y) =>
        Offset((rtl ? 1 - x : x) * size.width, y * size.height);

    switch (phase) {
      case SkyPhase.night:
        _stars(canvas, size, count: 60, alpha: 0.85);
        _moon(canvas, at(0.84, 0.30), 18);
      case SkyPhase.dawn:
        _stars(canvas, size, count: 28, alpha: 0.45);
        _moon(canvas, at(0.84, 0.30), 14, alpha: 0.6);
        _glow(
          canvas,
          at(0.5, 1.05),
          size.width * 0.7,
          const Color(0xFFFFB38A),
          0.30,
        );
      case SkyPhase.morning:
        _sun(canvas, at(0.82, 0.55), 22, const Color(0xFFFFE3A3));
      case SkyPhase.noon:
        _sun(canvas, at(0.80, 0.28), 24, const Color(0xFFFFF4CF));
      case SkyPhase.afternoon:
        _sun(canvas, at(0.82, 0.45), 24, const Color(0xFFFFD27A));
      case SkyPhase.sunset:
        _glow(
          canvas,
          at(0.82, 0.95),
          size.width * 0.6,
          const Color(0xFFFF8A4C),
          0.45,
        );
        _sun(canvas, at(0.82, 0.90), 28, const Color(0xFFFFA25E));
        _stars(canvas, size, count: 10, alpha: 0.35, maxY: 0.35);
    }
    _mosque(canvas, size);
  }

  void _stars(
    Canvas canvas,
    Size size, {
    required int count,
    required double alpha,
    double maxY = 0.7,
  }) {
    // The same sky every time: a fixed seed.
    final random = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * maxY;
      final r = 0.6 + random.nextDouble() * 1.1;
      paint.color = Colors.white.withValues(
        alpha: alpha * (0.35 + 0.65 * random.nextDouble()),
      );
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  void _glow(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _sun(Canvas canvas, Offset center, double radius, Color color) {
    _glow(canvas, center, radius * 4, color, 0.35);
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: 0.95),
    );
  }

  /// A crescent: a full disc with a sky-coloured disc over part of it.
  void _moon(
    Canvas canvas,
    Offset center,
    double radius, {
    double alpha = 0.95,
  }) {
    _glow(canvas, center, radius * 3, const Color(0xFFE8ECFF), 0.18 * alpha);
    canvas
      ..saveLayer(Rect.fromCircle(center: center, radius: radius * 2), Paint())
      ..drawCircle(
        center,
        radius,
        Paint()..color = const Color(0xFFF4F1E1).withValues(alpha: alpha),
      )
      ..drawCircle(
        center + Offset((rtl ? -1 : 1) * radius * 0.45, -radius * 0.25),
        radius * 0.88,
        Paint()..blendMode = BlendMode.clear,
      )
      ..restore();
  }

  /// Domes and two minarets, dark and soft, standing on the bottom edge.
  void _mosque(Canvas canvas, Size size) {
    // Drawn solid on a layer that is then laid down at 22%, so where the shapes overlap they
    // do not darken.
    final paint = Paint()..color = Colors.black;
    final base = size.height;
    final cx = size.width * (rtl ? 0.30 : 0.70);
    final path = Path()
      // Ground.
      ..addRect(Rect.fromLTRB(0, base - 8, size.width, base))
      // Hall and main dome.
      ..addRect(Rect.fromLTRB(cx - 46, base - 34, cx + 46, base))
      ..addOval(Rect.fromCircle(center: Offset(cx, base - 34), radius: 28))
      ..addRect(Rect.fromLTRB(cx - 1.5, base - 74, cx + 1.5, base - 58))
      // Side domes.
      ..addOval(Rect.fromCircle(center: Offset(cx - 46, base - 22), radius: 14))
      ..addOval(
        Rect.fromCircle(center: Offset(cx + 46, base - 22), radius: 14),
      );
    for (final x in [cx - 74, cx + 74]) {
      path
        ..addRect(Rect.fromLTRB(x - 5, base - 84, x + 5, base))
        ..addRect(Rect.fromLTRB(x - 7, base - 66, x + 7, base - 62))
        ..moveTo(x - 5, base - 84)
        ..lineTo(x, base - 98)
        ..lineTo(x + 5, base - 84)
        ..close();
    }
    canvas
      ..saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      )
      ..drawPath(path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.phase != phase || old.rtl != rtl;
}
