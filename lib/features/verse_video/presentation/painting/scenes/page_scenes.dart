import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// White paper, black letters, and room to breathe.
class MinimalScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF6E6A66), Color(0xFFA9A39B));

  @override
  Color get footer => const Color(0xFF4A4743);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(36, 130, 288, 340),
    ink: Color(0xFF161514),
    heard: Color(0xFFB4552D),
    largest: 48,
    leading: 1.08,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFFFAF8F4))
      ..drawRect(
        filmRect,
        radial(const Offset(180, 270), 460, const [
          Color(0x00E7E1D6),
          Color(0x66E7E1D6),
        ]),
      );
    // How far the verse has gone, as a fine line over the reference.
    final done = now.progress * 120;
    final line = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        const Offset(120, 548),
        const Offset(240, 548),
        line..color = const Color(0xFFDDD6CA),
      )
      ..drawLine(
        const Offset(240, 548),
        Offset(240 - done, 548),
        line..color = const Color(0xFFB4552D),
      );
  }
}

/// Letters of light on a dark wall.
class NeonScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF0B1424), Color(0xFF0F5A6B));

  @override
  Color get footer => const Color(0xFFA8F0F5);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(44, 170, 272, 280),
    ink: Color(0xFFE9FEFF),
    heard: Color(0xFFFFE9F6),
    largest: 46,
    shadow: Shadow(color: Color(0xFF19D3E6), blurRadius: 12),
  );

  static final _frame = RRect.fromRectAndRadius(
    const Rect.fromLTWH(24, 140, 312, 340),
    const Radius.circular(34),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(filmRect, Paint()..color = const Color(0xFF0A0F1C));
    // Bricks, seen only where the light reaches them.
    final brick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF16213A);
    final wall = Path();
    for (var row = 0; row < 30; row++) {
      final y = row * 22.0;
      wall
        ..moveTo(0, y)
        ..lineTo(360, y);
      for (var x = row.isEven ? 0.0 : 26.0; x < 360; x += 52) {
        wall
          ..moveTo(x, y)
          ..lineTo(x, y + 22);
      }
    }
    // It catches as a tube does, then holds.
    final caught = t < 0.9
        ? (math.sin(t * 47) > -0.2 ? ease(t / 0.9) : 0.15)
        : 1.0;
    final power = caught * (0.82 + 0.18 * now.voice);
    canvas
      ..drawPath(wall, brick)
      ..drawRect(
        filmRect,
        radial(const Offset(180, 310), 330, [
          Color.fromRGBO(20, 190, 215, 0.26 * power),
          Color.fromRGBO(190, 50, 150, 0.10 * power),
          const Color(0x990A0F1C),
        ]),
      );
    for (final (width, alpha) in const [
      (16.0, 0.10),
      (9.0, 0.20),
      (4.5, 0.55),
    ]) {
      canvas.drawRRect(
        _frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = const Color(0xFFFF4FB0).withValues(alpha: alpha * power),
      );
    }
    canvas.drawRRect(
      _frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFFFFE3F3).withValues(alpha: power),
    );
  }
}

/// A book cover: green leather, its gold tooling catching the light.
class EmeraldScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF0A3A2C), Color(0xFF6B5520));

  @override
  Color get footer => const Color(0xFFE9CB86);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(74, 190, 212, 236),
    ink: Color(0xFFF3D891),
    heard: Color(0xFFFFFFFF),
    largest: 38,
    entrance: WordEntrance.sweep,
    shadow: Shadow(color: Color(0xB3021A12), blurRadius: 4),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    const centre = Offset(180, 308);
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFF0B4231))
      ..drawRect(
        filmRect,
        radial(Offset(180 + math.sin(t * 0.3) * 110, 220), 430, const [
          Color(0x4D3FA37C),
          Color(0x000B4231),
          Color(0xB3021A12),
        ]),
      );
    // The gold is brightest where the light passes.
    final x = 180 + math.sin(t * 0.45) * 240;
    Paint gold(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = radial(Offset(x, 260), 300, const [
        Color(0xFFFFF0C2),
        Color(0xFFD9A84A),
        Color(0xFF8F6A26),
      ]).shader;
    const outer = Rect.fromLTRB(20, 36, 340, 552);
    canvas
      ..drawRect(outer, gold(2.4))
      ..drawRect(outer.deflate(7), gold(0.8))
      ..drawRect(outer.deflate(28), gold(1.2));
    final band = outer.deflate(17.5);
    for (var i = 0; i <= 11; i++) {
      final along = band.left + band.width * i / 11;
      canvas
        ..drawPath(khatam(Offset(along, band.top), 7), gold(0.9))
        ..drawPath(khatam(Offset(along, band.bottom), 7), gold(0.9));
    }
    for (var i = 1; i < 18; i++) {
      final down = band.top + band.height * i / 18;
      canvas
        ..drawPath(khatam(Offset(band.left, down), 7), gold(0.9))
        ..drawPath(khatam(Offset(band.right, down), 7), gold(0.9));
    }
    // The medallion, its petals opening once.
    final open = easeOut(t / 1.6 + 0.3);
    final medal = Path();
    for (var i = 0; i <= 96; i++) {
      final a = i * tau / 96;
      final r =
          mix(110, 126, open) + 8 * math.cos(a * 12).abs() + 2 * now.voice;
      final at = centre + Offset(math.cos(a) * r, math.sin(a) * r * 1.18);
      i == 0 ? medal.moveTo(at.dx, at.dy) : medal.lineTo(at.dx, at.dy);
    }
    medal.close();
    canvas
      ..drawPath(medal, Paint()..color = const Color(0x66021A12))
      ..drawPath(medal, gold(1.8));
    // A pendant above and below it, and a quarter in each corner.
    for (final sign in const [-1.0, 1.0]) {
      final at = centre + Offset(0, sign * 186);
      canvas
        ..drawPath(khatam(at, 15, t * 0.08), gold(1.2))
        ..drawCircle(at, 5, gold(1));
    }
    final inner = outer.deflate(28);
    canvas
      ..save()
      ..clipRect(inner);
    for (final corner in [
      inner.topLeft,
      inner.topRight,
      inner.bottomLeft,
      inner.bottomRight,
    ]) {
      canvas
        ..drawPath(khatam(corner, 62), gold(1.2))
        ..drawPath(khatam(corner, 44), gold(0.8))
        ..drawPath(khatam(corner, 22), gold(1));
    }
    canvas.restore();
  }
}

/// Words written in sand, the wind drawing its ripples round them.
class SandScene extends VideoScene {
  final _grains = Specks(71, 260);

  @override
  (Color, Color) get mood => const (Color(0xFFA0713F), Color(0xFF6B4423));

  @override
  Color get footer => const Color(0xFF4E2F14);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(30, 130, 300, 340),
    ink: Color(0xFF63401F),
    heard: Color(0xFF8E2F0E),
    largest: 52,
    entrance: WordEntrance.sweep,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    // The sun is low on the left: each ripple has a bright face and a dark one.
    final sand = mesh(31, 129, (column, row) {
      final x = column * 12.0, y = row * 5.0;
      final bend =
          math.sin(x * 0.016 + y * 0.004) * 1.6 +
          math.sin(x * 0.037 + 1.3) * 0.5;
      final ripple = math.sin(y * 0.21 + bend * 2.2 - t * 0.16);
      final dune = math.sin(x * 0.009 + y * 0.006 + 0.6);
      return (
        Offset(x, y),
        blend(
          const Color(0xFFBE8C54),
          const Color(0xFFF3D3A0),
          0.52 + 0.17 * ripple + 0.26 * dune,
        ),
      );
    });
    canvas.drawVertices(sand, BlendMode.dst, Paint());
    sand.dispose();
    canvas.drawRect(
      filmRect,
      radial(const Offset(180, 300), 400, const [
        Color(0x40FFE9C4),
        Color(0x00FFE9C4),
        Color(0x66703F16),
      ]),
    );
    final grain = Paint();
    for (final s in _grains.all) {
      final blown = s.size > 0.72;
      canvas.drawCircle(
        Offset(
          (s.x * 370 + (blown ? t * (22 + 40 * now.voice * s.size) : 0)) % 370,
          s.y * 640 + (blown ? math.sin(t + s.phase) * 5 : 0),
        ),
        0.4 + s.size * 0.7,
        grain
          ..color = s.phase > math.pi
              ? const Color(0x8CFFF1D2)
              : const Color(0x40633A16),
      );
    }
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    // The lit edge of the furrow, and then the furrow.
    canvas
      ..saveLayer(
        filmRect,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0xE6FFEFCF),
            BlendMode.srcIn,
          ),
      )
      ..translate(1.4, 1.6);
    layer.paint(canvas, now.t);
    canvas.restore();
    layer.paint(canvas, now.t);
  }
}
