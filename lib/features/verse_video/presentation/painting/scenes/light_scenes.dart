import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// A galaxy turning over the words.
class GalaxyScene extends VideoScene {
  final _stars = Specks(61, 900);
  final _far = Specks(62, 160);

  @override
  (Color, Color) get mood => const (Color(0xFF120C2E), Color(0xFF4A2C7A));

  @override
  Color get footer => const Color(0xFFDCCBFF);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 300, 308, 240),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFD9F0),
    largest: 46,
    entrance: WordEntrance.settle,
    shadow: Shadow(color: Color(0xE6070414), blurRadius: 10),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    const heart = Offset(180, 190);
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF07051A),
        Color(0xFF1A1040),
        Color(0xFF0A0720),
      ]),
    );
    final paint = Paint();
    for (final s in _far.all) {
      canvas.drawCircle(
        Offset(s.x * 360, s.y * 640),
        0.3 + s.size * 0.7,
        paint
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            0.2 + 0.18 * math.sin(t + s.phase),
          ),
      );
    }
    canvas
      ..save()
      ..translate(heart.dx, heart.dy)
      ..rotate(-0.38)
      ..scale(1, 0.44);
    for (final (r, color) in [
      (215.0, const Color(0x407A4BD8)),
      (130.0, const Color(0x55D46BC0)),
      (58.0, Color.fromRGBO(255, 236, 205, 0.75 + 0.2 * now.voice)),
    ]) {
      canvas.drawCircle(
        Offset.zero,
        r,
        radial(Offset.zero, r, [
          color,
          color.withValues(alpha: color.a * 0.35),
          color.withValues(alpha: 0),
        ]),
      );
    }
    for (final (i, s) in _stars.all.indexed) {
      final r = 12.0 + math.pow(s.x, 0.8).toDouble() * 205;
      // Two arms, looser towards their ends, the heart turning faster.
      final angle =
          (i.isEven ? 0.0 : math.pi) +
          math.log(r / 10) * 2.3 +
          // Most keep to an arm; the rest are strewn between.
          (i % 4 == 0 ? s.y * tau : (s.y - 0.5) * (s.size + 0.4) * 1.7) -
          t * (0.05 + 9 / (r + 50));
      final at = Offset(math.cos(angle), math.sin(angle)) * r;
      final glow = 0.55 + 0.35 * math.sin(t * 1.6 + s.phase);
      canvas.drawOval(
        Rect.fromCenter(
          center: at,
          width: 1 + s.size * 1.9,
          height: (1 + s.size * 1.9) / 0.55,
        ),
        paint
          ..color = blend(
            const Color(0xFFFFE9C4),
            i % 5 == 0 ? const Color(0xFFFF9AD5) : const Color(0xFF9FB4FF),
            s.x * 1.4,
          ).withValues(alpha: clamp01(glow * (1.1 - s.x * 0.5))),
      );
    }
    canvas.restore();
  }
}

/// A window of coloured glass, its panes lit one after another by the voice.
class GlassScene extends VideoScene {
  static const _colors = [
    Color(0xFF1F7AC2),
    Color(0xFFD9512C),
    Color(0xFF1FA38A),
    Color(0xFFF0B23A),
    Color(0xFF8A3FA0),
  ];

  @override
  (Color, Color) get mood => const (Color(0xFF14203F), Color(0xFF6B3A5E));

  @override
  Color get footer => const Color(0xFFFFE7BE);

  static const _room = Rect.fromLTWH(56, 214, 248, 236);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(66, 220, 228, 224),
    ink: Color(0xFFFFF9EC),
    heard: Color(0xFFFFD36B),
    largest: 40,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(filmRect, Paint()..color = const Color(0xFF080B18));
    final arch = Path()
      ..moveTo(24, 548)
      ..lineTo(24, 214)
      ..cubicTo(24, 118, 110, 84, 180, 34)
      ..cubicTo(250, 84, 336, 118, 336, 214)
      ..lineTo(336, 548)
      ..close();
    canvas
      ..save()
      ..clipPath(arch)
      ..drawRect(filmRect, Paint()..color = const Color(0xFF10182E));
    const step = 52.0;
    final lead = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..color = const Color(0xFF0A0D1A);
    for (var row = 0; row < 11; row++) {
      for (var column = 0; column < 7; column++) {
        final at = Offset(24 + column * step, 28 + row * step);
        final n = row * 7 + column;
        double lit(int k) => clamp01(
          0.5 +
              0.28 * math.sin(t * 0.7 + n * 1.9 + k * 2.4) +
              0.35 * now.voice * (0.5 + 0.5 * math.sin(n * 2.7 + k)),
        );
        Color pane(int k) => blend(
          const Color(0xFF0C1226),
          _colors[(n * 3 + k * 2) % _colors.length],
          0.25 + 0.75 * lit(k),
        );
        final cross = at + const Offset(step / 2, step / 2);
        canvas
          ..drawPath(
            Path()..addPolygon([
              for (var a = 0; a < 4; a++)
                cross +
                    Offset(math.cos(a * tau / 4), math.sin(a * tau / 4)) * 26,
            ], true),
            Paint()..color = pane(1),
          )
          ..drawPath(khatam(at, 25), Paint()..color = pane(0))
          ..drawPath(khatam(at, 25), lead)
          ..drawPath(khatam(at, 12, math.pi / 16), Paint()..color = pane(3))
          ..drawPath(khatam(at, 12, math.pi / 16), lead);
      }
    }
    canvas
      ..drawRect(
        filmRect,
        radial(const Offset(180, 250), 330, const [
          Color(0x00080B18),
          Color(0x33080B18),
          Color(0xB3080B18),
        ]),
      )
      // A quiet pane in the middle for the words.
      ..drawRRect(
        RRect.fromRectAndRadius(_room, const Radius.circular(26)),
        Paint()..color = const Color(0xE00C1226),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(_room, const Radius.circular(26)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFE9C27A),
      )
      ..restore()
      ..drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = const Color(0xFF3A2C22),
      )
      ..drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFC79A55),
      );
  }
}

/// Colours that flow into each other, and nothing else.
class GradientScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF3B2A8C), Color(0xFFE0607E));

  @override
  Color get footer => const Color(0xFFFFFFFF);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 130, 308, 340),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFEDB0),
    largest: 52,
    entrance: WordEntrance.rise,
    shadow: Shadow(color: Color(0x66200F50), blurRadius: 10),
  );

  static const _colors = [
    Color(0xFF1F1C66),
    Color(0xFF3F3AB8),
    Color(0xFF7A45C8),
    Color(0xFFC94F9C),
    Color(0xFFEF6F78),
    Color(0xFFF79A68),
  ];

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    // Slow waves choose the colour at each knot; the chip runs them together.
    final cloth = mesh(25, 43, (column, row) {
      final u = column / 24, v = row / 42;
      final wave =
          0.5 +
          0.5 *
              math.sin(
                u * 2.6 +
                    math.sin(v * 3.1 + t * 0.24) * 1.5 +
                    t * 0.21 +
                    now.voice * 0.25,
              );
      final other =
          0.5 + 0.5 * math.sin(v * 3.4 - t * 0.17 + math.cos(u * 2.2 + t * .2));
      final place = clamp01(wave * 0.55 + other * 0.45) * (_colors.length - 1);
      final i = place.floor().clamp(0, _colors.length - 2);
      return (
        Offset(u * 360, v * 640),
        blend(_colors[i], _colors[i + 1], ease(place - i)),
      );
    });
    canvas.drawVertices(cloth, BlendMode.dst, Paint());
    cloth.dispose();
  }
}
