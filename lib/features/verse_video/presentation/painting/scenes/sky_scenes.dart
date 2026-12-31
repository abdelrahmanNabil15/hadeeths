import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/core/widgets/card_art.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

const _cream = Color(0xFFFFFAF0);
const _gold = Color(0xFFFFD98A);

void _twinkle(
  Canvas canvas,
  Specks specks,
  double t, {
  double strength = 1,
  double foot = 640,
}) {
  final paint = Paint();
  for (final s in specks.all) {
    final y = s.y * foot;
    final alpha =
        strength * (0.3 + 0.3 * math.sin(t * 1.7 + s.phase)) * (1 - y / 800);
    if (alpha <= 0) continue;
    canvas.drawCircle(
      Offset((s.x * 360 + t * 1.2) % 360, y),
      0.3 + s.size * 0.75,
      paint..color = Color.fromRGBO(255, 255, 255, clamp01(alpha)),
    );
  }
}

/// Hills across the foot of the picture, [ridge] giving their height at each x.
void _hills(Canvas canvas, Color color, double Function(double x) ridge) {
  final path = Path()..moveTo(0, 640);
  for (var x = 0.0; x <= 360; x += 6) {
    path.lineTo(x, ridge(x));
  }
  canvas.drawPath(
    path
      ..lineTo(360, 640)
      ..close(),
    Paint()..color = color,
  );
}

/// Stars leave the sky and gather into each word as it is said.
class StarsScene extends VideoScene {
  final _sky = Specks(4, 260);
  final _travellers = Specks(11, 90);

  @override
  (Color, Color) get mood => const (Color(0xFF081633), Color(0xFF1D4A6B));

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(24, 100, 312, 330),
    ink: _cream,
    heard: _gold,
    largest: 50,
    shadow: Shadow(color: Color(0x99FFD98A), blurRadius: 9),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 640, const [
          Color(0xFF050B1F),
          Color(0xFF0C2146),
          Color(0xFF1D4A6B),
          Color(0xFFC98A6A),
        ]),
      )
      ..save()
      ..translate(180, 270)
      ..rotate(-0.75)
      ..scale(1, 0.26)
      ..drawCircle(
        Offset.zero,
        380,
        radial(Offset.zero, 380, const [
          Color(0x4296BEEB),
          Color(0x176E96DC),
          Color(0x005078C8),
        ]),
      )
      ..restore();
    _twinkle(canvas, _sky, now.t);
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    final page = layer.page(now.timeline.pageAt(now.t));
    final paint = Paint();
    for (final (i, word) in page.indexed) {
      if (word.word.isNumber) continue;
      final since = now.t - word.word.from;
      if (since < -1.2 || since > 1) continue;
      for (final (k, s) in _travellers.all.indexed) {
        final p = ease((since + 1.15 - s.size * 0.4) / 1.1);
        final gone = ease((since - 0.1) / 0.7);
        if (gone >= 1) continue;
        final start = Offset(((s.x + i * 0.37) % 1) * 360, s.y * 520);
        final end =
            word.at +
            Offset(
              (((k * 0.618) % 1) - 0.5) * word.width,
              (((k * 0.381) % 1) - 0.5) * word.height * 0.42,
            );
        final bend = math.sin(math.pi * p) * 46;
        final at =
            Offset.lerp(start, end, p)! +
            Offset(math.cos(s.phase), math.sin(s.phase)) * bend;
        canvas.drawCircle(
          at,
          0.5 + s.size * 0.6,
          paint
            ..color = blend(
              const Color(0xFFFFFFFF),
              _gold,
              p * 2,
            ).withValues(alpha: mix(0.3, 1, p) * (1 - gone)),
        );
      }
    }
    layer.paint(canvas, now.t);
  }

  @override
  void paintFront(Canvas canvas, Moment now) {
    _hills(
      canvas,
      const Color(0xFF4A4A63),
      (x) => 536 - 24 * math.sin(x * 0.014 + 0.5),
    );
    _hills(
      canvas,
      const Color(0xFF26304C),
      (x) => 562 - 18 * math.sin(x * 0.017 + 3),
    );
    _hills(
      canvas,
      const Color(0xFF0D1730),
      (x) => 588 - 10 * math.sin(x * 0.012 + 1.4),
    );
  }
}

/// Curtains of light over a cold ridge, brighter with the voice.
class AuroraScene extends VideoScene {
  final _sky = Specks(21, 200);

  @override
  (Color, Color) get mood => const (Color(0xFF04141F), Color(0xFF0D5B58));

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(24, 190, 312, 280),
    ink: Color(0xFFF4FFFB),
    heard: Color(0xFFA8FFD9),
    largest: 50,
    entrance: WordEntrance.rise,
    shadow: Shadow(color: Color(0xCC02121C), blurRadius: 8),
  );

  @override
  Color get footer => const Color(0xFFCFF5E6);

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF020813),
        Color(0xFF061C2C),
        Color(0xFF0B3A44),
      ]),
    );
    _twinkle(canvas, _sky, t, strength: 0.8, foot: 420);
    for (var band = 0; band < 3; band++) {
      final color = const [
        Color(0xFF3DF2A8),
        Color(0xFF35C6E8),
        Color(0xFF9A7BFF),
      ][band];
      double crest(double x) =>
          150 +
          band * 44 +
          math.sin(x * 0.011 + t * 0.32 + band * 1.9) * 42 +
          math.sin(x * 0.027 - t * 0.5 + band) * 14;
      // A curtain hung on the crest, its light uneven along it.
      final curtain = mesh(47, 4, (column, row) {
        final x = -8.0 + column * 8;
        final flicker =
            0.5 +
            0.5 *
                math.sin(x * 0.06 + t * 0.9 + band * 2) *
                math.sin(x * 0.019 - t * 0.4);
        final tall = 130 + 90 * flicker + 60 * now.voice;
        final alpha = (0.14 + 0.2 * now.voice) * (0.35 + 0.65 * flicker);
        final (up, strength) = const [
          (1.0, 0.0),
          (0.45, 1.0),
          (0.06, 1.8),
          (-0.16, 0.0),
        ][row];
        return (
          Offset(x, crest(x) - tall * up),
          color.withValues(alpha: clamp01(alpha * strength)),
        );
      });
      canvas.drawVertices(curtain, BlendMode.dst, Paint());
      curtain.dispose();
    }
    _hills(
      canvas,
      const Color(0xFF07202B),
      (x) =>
          520 - 46 * math.sin(x * 0.016 + 0.9).abs() - 6 * math.sin(x * 0.09),
    );
    _hills(
      canvas,
      const Color(0xFF020C14),
      (x) => 566 - 26 * math.sin(x * 0.021 + 2.2).abs(),
    );
  }
}

/// The full moon behind passing clouds.
class MoonScene extends VideoScene {
  final _sky = Specks(8, 150);
  final _clouds = Specks(31, 16);

  @override
  (Color, Color) get mood => const (Color(0xFF0B1230), Color(0xFF3B4B7C));

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 268, 308, 250),
    ink: Color(0xFFF6F4FF),
    heard: Color(0xFFFFEBB5),
    largest: 46,
    shadow: Shadow(color: Color(0xE6060A20), blurRadius: 9),
  );

  @override
  Color get footer => const Color(0xFFD9DDF5);

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    const moon = Offset(180, 158);
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF060A20),
        Color(0xFF16224C),
        Color(0xFF3B4B7C),
        Color(0xFF1A2348),
      ]),
    );
    _twinkle(canvas, _sky, t);
    canvas
      ..drawCircle(
        moon,
        230,
        radial(moon, 230, [
          Color.fromRGBO(235, 238, 255, 0.42 + 0.2 * now.voice),
          const Color(0x1FBFCBFF),
          const Color(0x00BFCBFF),
        ]),
      )
      ..drawCircle(moon, 62, Paint()..color = const Color(0xFFFBF6E2));
    for (final (x, y, r) in const [
      (-18.0, -14.0, 17.0),
      (14.0, -22.0, 11.0),
      (20.0, 12.0, 15.0),
      (-10.0, 22.0, 12.0),
      (-34.0, 12.0, 8.0),
    ]) {
      final at = moon + Offset(x, y);
      canvas.drawCircle(
        at,
        r * 1.3,
        radial(at, r * 1.3, const [
          Color(0x338A86A8),
          Color(0x268A86A8),
          Color(0x008A86A8),
        ]),
      );
    }
    // Each cloud is a few soft rounds that go together.
    for (final (i, s) in _clouds.all.indexed) {
      final speed = 5 + s.size * 7;
      final x = (s.x * 620 + t * speed) % 620 - 130;
      final y = 90 + s.y * 200 + (i.isEven ? 0 : 250);
      final wide = 60 + s.size * 60;
      canvas
        ..save()
        ..translate(x, y)
        ..scale(1, 0.3)
        ..drawCircle(
          Offset.zero,
          wide,
          radial(Offset.zero, wide, const [
            Color(0x5CB9C4EA),
            Color(0x2E8E9BCB),
            Color(0x008E9BCB),
          ]),
        )
        ..restore();
    }
  }
}

/// A whole day passes over a town while the verse is recited: dawn, noon, dusk and night.
class DayScene extends VideoScene {
  final _sky = Specks(2, 200);

  static const _keys = <(double, Color, Color, Color)>[
    (0, Color(0xFF23305F), Color(0xFFC9667A), Color(0xFFFFC48A)),
    (0.16, Color(0xFF2F6FAE), Color(0xFF7FB6D2), Color(0xFFFFE1B0)),
    (0.42, Color(0xFF1668B0), Color(0xFF3F97CF), Color(0xFFA9DBE6)),
    (0.62, Color(0xFF40407F), Color(0xFFD9604F), Color(0xFFFFB35C)),
    (0.76, Color(0xFF141C47), Color(0xFF46346E), Color(0xFFC25A68)),
    (1, Color(0xFF040A20), Color(0xFF0B1C45), Color(0xFF24426F)),
  ];

  @override
  (Color, Color) get mood => const (Color(0xFF23305F), Color(0xFFC9667A));

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(24, 90, 312, 300),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFE08A),
    largest: 50,
    shadow: Shadow(color: Color(0xD908183C), blurRadius: 9),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final p = clamp01(now.t / math.max(1, now.timeline.duration - 2.2));
    var k = 0;
    while (k < _keys.length - 2 && p > _keys[k + 1].$1) {
      k++;
    }
    final (from, a1, a2, a3) = _keys[k];
    final (to, b1, b2, b3) = _keys[k + 1];
    final q = (p - from) / (to - from);
    final low = blend(a3, b3, q);
    canvas.drawRect(
      filmRect,
      vertical(0, 500, [blend(a1, b1, q), blend(a2, b2, q), low]),
    );
    final night = ease((p - 0.66) / 0.2);
    if (night > 0) _twinkle(canvas, _sky, now.t, strength: night * 1.4);
    Offset arc(double u) =>
        Offset(mix(-20, 380, 1 - u), 488 - math.sin(math.pi * u) * 415);
    if (p < 0.72) {
      final sun = arc(clamp01(p / 0.7));
      final near = 1 - math.sin(math.pi * clamp01(p / 0.7));
      canvas
        ..drawCircle(
          sun,
          190,
          radial(sun, 190, [
            blend(const Color(0xBFFFF8D7), const Color(0xF2FFE196), near),
            const Color(0x33FFC878),
            const Color(0x00FFBE6E),
          ]),
        )
        ..drawCircle(
          sun,
          mix(17, 25, near),
          Paint()
            ..color = blend(
              const Color(0xFFFFFBE2),
              const Color(0xFFFFC65C),
              near,
            ),
        );
    }
    if (p > 0.66) {
      final moon = arc(clamp01((p - 0.66) / 0.62));
      canvas
        ..drawCircle(
          moon,
          120,
          radial(moon, 120, const [
            Color(0x59D2E1FF),
            Color(0x1AB4CDFF),
            Color(0x00B4CDFF),
          ]),
        )
        ..drawPath(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: moon, radius: 20)),
            Path()..addOval(
              Rect.fromCircle(center: moon + const Offset(9, -5), radius: 17),
            ),
          ),
          Paint()..color = const Color(0xFFFDF6DF),
        );
    }
    _hills(
      canvas,
      blend(
        blend(low, const Color(0xFF2B5472), .45),
        const Color(0xFF1A2C55),
        night * .8,
      ),
      (x) => 486 - math.sin(x * .011 + .6).abs() * 34 - math.sin(x * .03) * 6,
    );
    _hills(
      canvas,
      blend(
        blend(low, const Color(0xFF173A4E), .75),
        const Color(0xFF0D1B3A),
        night,
      ),
      (x) => 512 - math.sin(x * .014 + 2.1).abs() * 34 - math.sin(x * .038) * 6,
    );
    _town(canvas, night, ease((p - 0.6) / 0.15));
  }

  void _town(Canvas canvas, double night, double lit) {
    final wall = Paint()
      ..color = blend(const Color(0xFF122C3C), const Color(0xFF060D20), night);
    final town = Path();
    for (final (x, w, h) in const [
      (0.0, 360.0, 8.0),
      (20.0, 46.0, 26.0),
      (74.0, 30.0, 40.0),
      (250.0, 40.0, 30.0),
      (298.0, 62.0, 22.0),
      (128.0, 104.0, 42.0),
      (112.0, 10.0, 100.0),
      (238.0, 10.0, 100.0),
      (109.0, 16.0, 74.0),
      (235.0, 16.0, 74.0),
    ]) {
      if (w == 16) {
        town.addRect(Rect.fromLTWH(x, 540 - h, w, 4));
      } else {
        town.addRect(Rect.fromLTWH(x, 540 - h, w, 640));
      }
    }
    town
      ..moveTo(142, 499)
      ..cubicTo(132, 462, 168, 458, 180, 438)
      ..cubicTo(192, 458, 228, 462, 218, 499)
      ..close()
      ..addRect(const Rect.fromLTWH(179, 426, 2, 14))
      ..addPolygon(const [
        Offset(111, 441),
        Offset(117, 420),
        Offset(123, 441),
      ], true)
      ..addPolygon(const [
        Offset(237, 441),
        Offset(243, 420),
        Offset(249, 441),
      ], true);
    canvas.drawPath(town, wall);
    if (lit <= 0) return;
    final light = Paint()..color = Color.fromRGBO(255, 205, 110, lit * 0.95);
    for (final (x, y) in const [
      (30.0, 522.0),
      (46.0, 524.0),
      (82.0, 512.0),
      (92.0, 526.0),
      (258.0, 520.0),
      (274.0, 526.0),
      (312.0, 528.0),
      (336.0, 530.0),
      (115.0, 480.0),
      (241.0, 480.0),
    ]) {
      canvas.drawRect(Rect.fromLTWH(x, y, 4, 6), light);
    }
    for (var i = 0; i < 5; i++) {
      final x = 143.0 + i * 18;
      canvas.drawPath(
        Path()
          ..moveTo(x - 5, 532)
          ..lineTo(x - 5, 518)
          ..quadraticBezierTo(x - 5, 512, x, 509)
          ..quadraticBezierTo(x + 5, 512, x + 5, 518)
          ..lineTo(x + 5, 532)
          ..close(),
        light,
      );
    }
  }
}

/// Lanterns swinging in a warm night, their light rising and falling with the voice.
class LanternsScene extends VideoScene {
  final _dust = Specks(17, 60);

  @override
  (Color, Color) get mood => const (Color(0xFF1B0F2E), Color(0xFF7A3B2A));

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 262, 308, 270),
    ink: Color(0xFFFFF6E3),
    heard: Color(0xFFFFCB6B),
    largest: 46,
    entrance: WordEntrance.settle,
    shadow: Shadow(color: Color(0xCC12081E), blurRadius: 8),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF120A22),
        Color(0xFF2C1638),
        Color(0xFF5C2A33),
        Color(0xFF2A1220),
      ]),
    );
    final shapes = FanousShape.values;
    for (final (i, (x, y, width)) in const [
      (62.0, 118.0, 46.0),
      (298.0, 96.0, 44.0),
      (180.0, 62.0, 66.0),
    ].indexed) {
      final tilt = math.sin(t * (0.7 + i * 0.13) + i * 2) * 0.045;
      final centre = Offset(x, y + width * 0.9);
      canvas.drawCircle(
        centre,
        width * 2.6,
        radial(centre, width * 2.6, [
          Color.fromRGBO(255, 190, 96, 0.28 + 0.34 * now.voice),
          const Color(0x14FFA850),
          const Color(0x00FFA850),
        ]),
      );
      CardArt.hang(
        canvas,
        shapes[i % shapes.length],
        x,
        y,
        width,
        glow: 0.6 + 0.4 * now.voice,
        tilt: tilt,
      );
    }
    final paint = Paint();
    for (final s in _dust.all) {
      final y = (s.y * 640 - t * (5 + s.size * 9)) % 640;
      final glow = 0.5 + 0.5 * math.sin(t * 1.3 + s.phase);
      canvas.drawCircle(
        Offset(s.x * 360 + math.sin(t * 0.5 + s.phase) * 9, y),
        0.5 + s.size * 1.3,
        paint..color = Color.fromRGBO(255, 214, 140, 0.12 + 0.4 * glow),
      );
    }
  }
}
