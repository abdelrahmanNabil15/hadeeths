import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// Afternoon light through a carved window, crossing the wall slowly.
class WindowScene extends VideoScene {
  final _dust = Specks(9, 60);
  ui.Image? _light;

  static const _size = Size(300, 430);

  @override
  (Color, Color) get mood => const (Color(0xFF8E4629), Color(0xFF451C18));

  @override
  Color get footer => const Color(0xFFFFE0B0);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(30, 150, 300, 310),
    ink: Color(0xFF3A120C),
    heard: Color(0xFFA8320F),
    largest: 50,
  );

  /// The window's light on the wall: a soft one and, over it, a sharper one.
  ui.Image _draw() => still(_size.width, _size.height, 1.5, (canvas) {
    final arch = Path()
      ..moveTo(40, 425)
      ..lineTo(40, 160)
      ..cubicTo(40, 84, 104, 46, 150, 14)
      ..cubicTo(196, 46, 260, 84, 260, 160)
      ..lineTo(260, 425)
      ..close();
    final openings = Path();
    const step = 36.0;
    for (var j = 0; j < 13; j++) {
      for (var i = 0; i < 9; i++) {
        final at = Offset(i * step, j * step);
        openings
          ..addPath(khatam(at, 15.5), Offset.zero)
          ..addPolygon([
            for (var a = 0; a < 8; a++)
              at +
                  const Offset(step / 2, step / 2) +
                  Offset(math.cos(a * tau / 8), math.sin(a * tau / 8)) *
                      (a.isOdd ? 4.4 : 11),
          ], true);
      }
    }
    final light = Path.combine(PathOperation.intersect, arch, openings);
    canvas
      ..drawPath(
        light,
        Paint()
          ..color = const Color(0x8CFFB25E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      )
      ..drawPath(
        light,
        Paint()
          ..color = const Color(0x9EFFCF86)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
      );
  });

  @override
  void paint(Canvas canvas, Moment now) {
    final lit = ease(now.t / 1.6 + 0.35);
    final light = _light ??= _draw();
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 640, const [
          Color(0xFF9A4F2C),
          Color(0xFF7C3A24),
          Color(0xFF451C18),
        ]),
      )
      ..save()
      ..translate(mix(-40, 95, ease(now.progress)), mix(30, -10, now.progress))
      ..transform(
        (Matrix4.identity()
              ..setEntry(1, 0, 0.16)
              ..setEntry(0, 1, -0.34)
              ..setEntry(0, 3, 130)
              ..setEntry(1, 3, -28))
            .storage,
      )
      ..drawImageRect(
        light,
        Rect.fromLTWH(0, 0, light.width.toDouble(), light.height.toDouble()),
        const Rect.fromLTWH(-20, -10, 430, 640),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, lit)
          ..filterQuality = FilterQuality.medium,
      )
      ..restore()
      ..drawRect(
        filmRect,
        radial(const Offset(180, 305), 225, [
          Color.fromRGBO(255, 226, 170, 0.93 * lit),
          Color.fromRGBO(255, 214, 150, 0.72 * lit),
          const Color(0x00FFCD8C),
        ]),
      );
    final paint = Paint();
    for (final s in _dust.all) {
      final glow = math.sin(now.t * 1.2 + s.phase);
      canvas.drawCircle(
        Offset(
          (s.x * 360 + now.t * 5 * (0.3 + s.size)) % 360,
          (s.y * 640 - now.t * 7 * (0.3 + s.size)) % 640,
        ),
        0.4 + s.size * 1.1,
        paint
          ..color = Color.fromRGBO(
            255,
            241,
            207,
            lit * (0.2 + .35 * glow * glow),
          ),
      );
    }
  }

  @override
  void paintFront(Canvas canvas, Moment now) => canvas.drawRect(
    const Rect.fromLTWH(0, 510, 360, 130),
    vertical(510, 640, const [
      Color(0x00321210),
      Color(0xD9321210),
      Color(0xFF321210),
    ]),
  );

  @override
  void dispose() => _light?.dispose();
}

/// Tilework that builds itself round the words, a ring for each one said.
class RosetteScene extends VideoScene {
  static const _centre = Offset(180, 296);
  static const _colors = [
    Color(0xFFF4B942),
    Color(0xFFE2552F),
    Color(0xFFF6EAD2),
    Color(0xFF1FB5A8),
  ];

  @override
  (Color, Color) get mood => const (Color(0xFF0B5560), Color(0xFF032C3C));

  @override
  Color get footer => const Color(0xFFF6EAD2);

  @override
  WordStyle get words => WordStyle(
    room: Rect.fromCenter(center: _centre, width: 218, height: 196),
    ink: const Color(0xFFFDF5E2),
    heard: const Color(0xFFFFD268),
    largest: 34,
  );

  Offset _on(double r, double step) =>
      Offset(math.cos(step * tau / 16), math.sin(step * tau / 16)) * r;

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFF0B5560))
      ..drawRect(
        filmRect,
        radial(_centre, 420, const [
          Color(0xBF239696),
          Color(0x80084655),
          Color(0xD9021C2A),
        ]),
      )
      ..save()
      ..translate(_centre.dx, _centre.dy)
      ..rotate(t * 0.012);
    final said = [
      for (final word in now.timeline.words)
        if (!word.isNumber) word,
    ];
    // Eight rings fill the picture; a longer verse lays each over several words.
    const rings = 8;
    for (var ring = 0; ring < rings; ring++) {
      final first = said[(ring * said.length / rings).floor()];
      final from = said.length >= rings
          ? first.from
          : mix(said.first.from, said.last.to, ring / rings);
      final p = (t - from) / 1.5;
      if (p <= 0) continue;
      final near = 142 * math.pow(1.137, ring).toDouble();
      final far = near * 1.137;
      final turn = ring.isOdd ? 0.5 : 0.0;
      final middle = math.sqrt(near * far);
      final gems = Paint()..color = const Color(0xD9052D3A);
      for (var i = 0; i < 16; i++) {
        final q = ease(p * 2.2 - i / 16 * 1.1);
        if (q <= 0) continue;
        final a = i + turn;
        final at = _on(middle * 1.02, a);
        final grown = mix(0.3, 1, easeOut(q));
        Offset near2(Offset point) => at + (point - at) * grown;
        canvas
          ..drawPath(
            Path()..addPolygon([
              near2(_on(near * 1.015, a)),
              near2(_on(middle, a + 0.43)),
              near2(_on(far * 1.073, a)),
              near2(_on(middle, a - 0.43)),
            ], true),
            Paint()
              ..color = _colors[ring % _colors.length].withValues(alpha: q),
          )
          ..drawPath(khatam(at, (far - near) * 0.2 * q), gems);
      }
      final line = Path();
      final reach = clamp01(p * 1.3) * 32;
      for (var i = 0; i <= reach; i++) {
        final at = _on(i.isOdd ? far * 1.07 : middle, i / 2 + turn + 0.5);
        i == 0 ? line.moveTo(at.dx, at.dy) : line.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFFFF3D6),
      );
    }
    canvas
      ..restore()
      ..drawCircle(_centre, 139, Paint()..color = const Color(0xFF08404C))
      ..drawArc(
        Rect.fromCircle(center: _centre, radius: 139),
        -math.pi / 2,
        -tau * ease(t / 1.4),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFF6EAD2),
      )
      ..drawCircle(
        _centre,
        139,
        radial(_centre, 139, [
          Color.fromRGBO(244, 185, 66, 0.05 + 0.13 * now.voice),
          const Color(0x00F4B942),
        ]),
      );
  }

  @override
  void paintFront(Canvas canvas, Moment now) => canvas.drawRect(
    const Rect.fromLTWH(0, 520, 360, 120),
    vertical(520, 640, const [
      Color(0x00021C2A),
      Color(0xEB021C2A),
      Color(0xFF021C2A),
    ]),
  );
}

/// Folds of cloth moved by a slow breath.
class SilkScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF3D0F24), Color(0xFF8F2C3F));

  @override
  Color get footer => const Color(0xFFFFE2C9);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 150, 308, 320),
    ink: Color(0xFFFFF4E4),
    heard: Color(0xFFFFCE7A),
    largest: 50,
    entrance: WordEntrance.sweep,
    shadow: Shadow(color: Color(0xB326060F), blurRadius: 8),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [Color(0xFF2B0A19), Color(0xFF5E1A2E)]),
    );
    const across = 61;
    final cloth = mesh(across, 22, (column, row) {
      final y = -10.0 + row * 31.5;
      final u = column / (across - 1);
      final sway =
          math.sin(y * 0.0085 + now.t * 0.35 + u * 7) * (26 + 10 * now.voice) +
          math.sin(y * 0.019 - now.t * 0.22 + u * 15) * 9;
      // Light and shade across each fold, slipping slowly along the cloth.
      final fold = math.sin(u * 34 + math.sin(y * 0.006 + now.t * 0.25) * 1.6);
      final sheen = math.pow(
        0.5 +
            0.5 *
                math.sin(
                  u * 34 + 0.9 + math.sin(y * 0.006 + now.t * .25) * 1.6,
                ),
        6,
      );
      return (
        Offset(-60 + u * 480 + sway, y),
        blend(
          blend(
            const Color(0xFF3A0D20),
            const Color(0xFF9A2C44),
            0.5 + 0.5 * fold,
          ),
          const Color(0xFFE08A78),
          sheen * (0.35 + 0.3 * math.sin(now.t * 0.4 + u * 5 + y * 0.004)),
        ),
      );
    });
    canvas.drawVertices(cloth, BlendMode.dst, Paint());
    cloth.dispose();
    canvas.drawRect(
      filmRect,
      radial(const Offset(180, 310), 380, const [
        Color(0x731C0510),
        Color(0x261C0510),
        Color(0xA61C0510),
      ]),
    );
  }
}

/// Gold in the air, stirred by the voice.
class GoldDustScene extends VideoScene {
  final _grains = Specks(23, 260);

  @override
  (Color, Color) get mood => const (Color(0xFF120D08), Color(0xFF6A4A1B));

  @override
  Color get footer => const Color(0xFFEBCF97);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 140, 308, 330),
    ink: Color(0xFFFFF1CF),
    heard: Color(0xFFFFC44D),
    largest: 50,
    shadow: Shadow(color: Color(0x80FFB43C), blurRadius: 10),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFF0C0906))
      ..drawRect(
        filmRect,
        radial(const Offset(180, 330), 400, [
          Color.fromRGBO(140, 92, 30, 0.50 + 0.25 * now.voice),
          const Color(0x33503410),
          const Color(0x000C0906),
        ]),
      );
    final paint = Paint();
    for (final s in _grains.all) {
      final speed = 6 + s.size * 16;
      final y = (s.y * 660 - t * speed) % 660;
      final x =
          s.x * 380 -
          10 +
          math.sin(y * 0.012 + s.phase + t * 0.3) * (16 + 14 * now.voice);
      final spark = math.pow(
        0.5 + 0.5 * math.sin(t * (1.4 + s.size) + s.phase),
        3,
      );
      canvas.drawCircle(
        Offset(x, y),
        0.4 + s.size * s.size * 2.1,
        paint
          ..color = Color.fromRGBO(255, 205, 110, clamp01(0.12 + 0.75 * spark)),
      );
    }
  }
}
