import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/afloat.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// A soft round cloud of [size] at [at].
void _puff(Canvas canvas, Offset at, double size, Color color) {
  for (final (dx, dy, r) in const [
    (-0.55, 0.12, 0.42),
    (-0.15, -0.12, 0.55),
    (0.32, -0.02, 0.48),
    (0.68, 0.16, 0.32),
    (0.05, 0.2, 0.5),
  ]) {
    final c = at + Offset(dx, dy) * size;
    canvas.drawCircle(
      c,
      r * size,
      radial(c, r * size, [
        color,
        color.withValues(alpha: color.a * 0.55),
        color.withValues(alpha: 0),
      ]),
    );
  }
}

/// Flying slowly between clouds at sunrise.
class CloudsScene extends VideoScene {
  final _clouds = Specks(31, 22);

  @override
  (Color, Color) get mood => const (Color(0xFF6C7FC0), Color(0xFFE79A8E));

  @override
  Color get footer => const Color(0xFF3B2F5C);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 120, 308, 300),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFF0B8),
    largest: 50,
    entrance: WordEntrance.rise,
    shadow: Shadow(color: Color(0xCC4A3A7A), blurRadius: 10),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    const sun = Offset(270, 120);
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 640, const [
          Color(0xFF4C5FA8),
          Color(0xFF8E86C4),
          Color(0xFFE9A6A0),
          Color(0xFFFFD9B0),
        ]),
      )
      ..drawCircle(
        sun,
        240,
        radial(sun, 240, [
          Color.fromRGBO(255, 214, 150, 0.6 + 0.25 * now.voice),
          const Color(0x40FF9E70),
          const Color(0x00FF9E70),
        ])..blendMode = BlendMode.plus,
      );
    // From far and small to near and large, the near ones passing faster.
    final clouds = _clouds.all.toList()
      ..sort((a, b) => a.size.compareTo(b.size));
    for (final c in clouds) {
      final size = mix(26, 118, c.size);
      final x = (c.x * 620 + now.t * mix(3, 15, c.size)) % 620 - 130;
      final y =
          mix(250, 640, c.size * 0.75 + c.y * 0.25) +
          math.sin(now.t * 0.3 + c.phase) * 4;
      _puff(
        canvas,
        Offset(x, y),
        size,
        blend(
          const Color(0xFFF6C9C4),
          const Color(0xFFFFFFFF),
          c.y,
        ).withValues(alpha: mix(0.35, 0.8, c.size)),
      );
    }
  }
}

/// A meadow at night, fireflies rising with the voice.
class FirefliesScene extends VideoScene {
  final _flies = Specks(37, 46);
  final _blades = Specks(38, 150);
  final _sky = Specks(39, 90);

  @override
  (Color, Color) get mood => const (Color(0xFF0A2420), Color(0xFF1D4A35));

  @override
  Color get footer => const Color(0xFFDDF2C8);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 110, 308, 310),
    ink: Color(0xFFF7FFE9),
    heard: Color(0xFFE9FF9A),
    largest: 50,
    shadow: Shadow(color: Color(0xCC03110D), blurRadius: 9),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF041213),
        Color(0xFF0B2B2B),
        Color(0xFF1F5140),
        Color(0xFF0A1F16),
      ]),
    );
    final paint = Paint();
    for (final s in _sky.all) {
      canvas.drawCircle(
        Offset(s.x * 360, s.y * 330),
        0.3 + s.size * 0.7,
        paint
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            0.2 + 0.2 * math.sin(t * 1.4 + s.phase),
          ),
      );
    }
    for (var layer = 0; layer < 3; layer++) {
      final foot = 640.0;
      final tall = 150.0 - layer * 34;
      final blade = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.4 + layer * 0.7
        ..color = const [
          Color(0xFF17402F),
          Color(0xFF0E2C20),
          Color(0xFF061711),
        ][layer];
      final path = Path();
      for (final (i, s) in _blades.all.indexed) {
        if (i % 3 != layer) continue;
        final x = s.x * 380 - 10;
        final height = tall * (0.55 + s.size * 0.6);
        final lean =
            math.sin(t * 0.8 + x * 0.02 + s.phase * 0.2) * 12 +
            (s.phase - math.pi) * 5;
        path
          ..moveTo(x, foot)
          ..quadraticBezierTo(x, foot - height * 0.6, x + lean, foot - height);
      }
      canvas.drawPath(path, blade);
    }
    for (final s in _flies.all) {
      final beat = math.pow(
        0.5 + 0.5 * math.sin(t * (0.9 + s.size) + s.phase),
        2,
      );
      final at = Offset(
        s.x * 360 + math.sin(t * 0.4 + s.phase) * 26,
        610 -
            s.y * 330 -
            now.voice * 16 * s.size +
            math.cos(t * 0.5 + s.phase * 2) * 18,
      );
      final r = 5 + s.size * 7;
      canvas
        ..drawCircle(
          at,
          r,
          radial(at, r, [
            Color.fromRGBO(226, 255, 130, 0.55 * beat),
            const Color(0x00E2FF82),
          ]),
        )
        ..drawCircle(
          at,
          1 + s.size * 0.6,
          paint..color = Color.fromRGBO(248, 255, 205, clamp01(beat * 1.1)),
        );
    }
  }
}

/// Snow falling over quiet hills.
class SnowScene extends VideoScene {
  final _flakes = Specks(43, 170);

  @override
  (Color, Color) get mood => const (Color(0xFF33486B), Color(0xFF8FA6C4));

  @override
  Color get footer => const Color(0xFF24344F);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 90, 308, 310),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFE2A6),
    largest: 50,
    shadow: Shadow(color: Color(0xCC1B2A45), blurRadius: 9),
  );

  void _tree(Canvas canvas, Offset foot, double tall, Color color) {
    final tree = Path();
    for (var i = 0; i < 4; i++) {
      final top = foot.dy - tall * (1 - i * 0.2);
      final wide = tall * (0.13 + i * 0.065);
      tree
        ..moveTo(foot.dx, top)
        ..lineTo(foot.dx + wide, top + tall * 0.34)
        ..lineTo(foot.dx - wide, top + tall * 0.34)
        ..close();
    }
    canvas.drawPath(tree, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 560, const [
        Color(0xFF1E2F50),
        Color(0xFF486189),
        Color(0xFFA9B9D3),
      ]),
    );
    void hill(double y, double swell, double shift, Color top, Color foot) {
      final path = Path()..moveTo(0, 640);
      for (var x = 0.0; x <= 360; x += 6) {
        path.lineTo(x, y + math.sin(x * 0.012 + shift) * swell);
      }
      canvas.drawPath(
        path
          ..lineTo(360, 640)
          ..close(),
        vertical(y - swell, 640, [top, foot]),
      );
    }

    hill(440, 24, 0.4, const Color(0xFF8CA0C0), const Color(0xFFB7C6DC));
    for (final (x, tall) in const [
      (34.0, 62.0),
      (58.0, 84.0),
      (88.0, 54.0),
      (268.0, 58.0),
      (296.0, 92.0),
      (326.0, 70.0),
    ]) {
      _tree(
        canvas,
        Offset(x, 478 + math.sin(x * 0.014 + 2) * 14),
        tall,
        const Color(0xFF3B5272),
      );
    }
    hill(488, 18, 2.2, const Color(0xFFD3DEED), const Color(0xFFF2F6FB));
    final flake = Paint();
    for (final s in _flakes.all) {
      final speed = 14 + s.size * 34;
      final y = (s.y * 660 + t * speed) % 660 - 10;
      final x =
          (s.x * 380 + math.sin(t * 0.6 + s.phase) * (6 + 10 * now.voice)) %
          380;
      canvas.drawCircle(
        Offset(x - 10, y),
        0.7 + s.size * s.size * 2.6,
        flake..color = Color.fromRGBO(255, 255, 255, 0.35 + 0.5 * s.size),
      );
    }
  }
}

/// Blossom petals carried across a pale morning.
class PetalsScene extends VideoScene {
  final _petals = Specks(47, 64);
  final _flowers = Specks(48, 70);

  @override
  (Color, Color) get mood => const (Color(0xFFB4637C), Color(0xFFE9A9B4));

  @override
  Color get footer => const Color(0xFF7A2F49);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(28, 200, 304, 310),
    ink: Color(0xFF6B2340),
    heard: Color(0xFFC2185B),
    largest: 50,
    entrance: WordEntrance.sweep,
  );

  /// The branch across the top corner, [spread] of its flowers open.
  void _branch(Canvas canvas, double sway) {
    final wood = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6A4650);
    canvas
      ..save()
      ..rotate(sway * 0.012);
    for (final (from, bend, to, width) in const [
      (Offset(-10, 40), Offset(120, 66), Offset(300, 46), 5.0),
      (Offset(110, 58), Offset(160, 96), Offset(196, 142), 2.6),
      (Offset(200, 56), Offset(250, 90), Offset(312, 104), 2.2),
      (Offset(40, 48), Offset(70, 92), Offset(74, 140), 2.2),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy),
        wood..strokeWidth = width,
      );
    }
    const lines = [
      (Offset(-10, 40), Offset(300, 46)),
      (Offset(110, 58), Offset(196, 142)),
      (Offset(200, 56), Offset(312, 104)),
      (Offset(40, 48), Offset(74, 140)),
    ];
    final heart = Paint()..color = const Color(0xFFE9A94F);
    for (final (i, s) in _flowers.all.indexed) {
      final (a, b) = lines[i % lines.length];
      final at = Offset.lerp(a, b, s.x)! + Offset(0, (s.y - 0.4) * 30 + 6);
      final r = 4.5 + s.size * 5;
      final color = blend(
        const Color(0xFFFFF1F3),
        const Color(0xFFF291AB),
        s.y,
      );
      for (var p = 0; p < 5; p++) {
        final angle = s.phase + p * tau / 5;
        canvas.drawCircle(
          at + Offset(math.cos(angle), math.sin(angle)) * r * 0.62,
          r * 0.56,
          Paint()..color = color.withValues(alpha: 0.92),
        );
      }
      canvas.drawCircle(at, r * 0.2, heart);
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 640, const [
          Color(0xFFFCE4E4),
          Color(0xFFFBEFEA),
          Color(0xFFF6D3D6),
        ]),
      )
      ..drawRect(
        filmRect,
        radial(const Offset(180, 330), 300, [
          Color.fromRGBO(255, 255, 255, 0.55 + 0.25 * now.voice),
          const Color(0x00FFFFFF),
        ]),
      );
    _branch(canvas, math.sin(t * 0.6));
    paintPetals(canvas, _petals.all, t, const [
      Color(0xBFF7B4C4),
      Color(0xBFE77F9C),
    ]);
  }
}

/// Paper lanterns let go into the night, more of them as the verse goes on.
class SkyLanternsScene extends VideoScene {
  final _lanterns = Specks(53, 34);
  final _sky = Specks(54, 120);

  @override
  (Color, Color) get mood => const (Color(0xFF16173A), Color(0xFF6A3550));

  @override
  Color get footer => const Color(0xFFFFDDB0);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 170, 308, 300),
    ink: Color(0xFFFFF7E8),
    heard: Color(0xFFFFC76B),
    largest: 50,
    shadow: Shadow(color: Color(0xE60D0D26), blurRadius: 10),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF0A0B24),
        Color(0xFF22204A),
        Color(0xFF5A3052),
        Color(0xFF2A1530),
      ]),
    );
    final paint = Paint();
    for (final s in _sky.all) {
      canvas.drawCircle(
        Offset(s.x * 360, s.y * 520),
        0.3 + s.size * 0.7,
        paint..color = Color.fromRGBO(255, 255, 255, 0.15 + 0.25 * s.size),
      );
    }
    final lanterns = _lanterns.all.toList()
      ..sort((a, b) => a.size.compareTo(b.size));
    for (final s in lanterns) {
      final w = mix(5, 27, s.size * s.size);
      final h = w * 1.28;
      final y = 700 - (s.y * 760 + t * mix(5, 17, s.size)) % 760;
      // The near ones keep to the sides, off the words.
      final across = s.size < 0.45
          ? s.x
          : s.x < 0.5
          ? s.x * 0.34
          : 1 - (1 - s.x) * 0.34;
      final x =
          across * 360 + math.sin(t * 0.35 + s.phase) * mix(4, 15, s.size);
      final flame =
          0.8 + 0.12 * math.sin(t * 5 + s.phase * 3) + 0.2 * now.voice;
      final at = Offset(x, y);
      final body = Path()
        ..moveTo(x - w * 0.36, y + h * 0.5)
        ..cubicTo(x - w * 0.62, y, x - w * 0.6, y - h * 0.5, x, y - h * 0.54)
        ..cubicTo(
          x + w * 0.6,
          y - h * 0.5,
          x + w * 0.62,
          y,
          x + w * 0.36,
          y + h * 0.5,
        )
        ..close();
      canvas
        ..drawCircle(
          at,
          w * 2,
          radial(at, w * 2, [
            Color.fromRGBO(255, 165, 80, 0.34 * flame),
            const Color(0x00FFA550),
          ]),
        )
        ..drawPath(
          body,
          vertical(y - h * 0.5, y + h * 0.5, [
            const Color(0xFFD9602E),
            const Color(0xFFFFA24A),
            blend(const Color(0xFFFFC36B), const Color(0xFFFFF3CC), flame),
          ]),
        );
    }
  }
}
