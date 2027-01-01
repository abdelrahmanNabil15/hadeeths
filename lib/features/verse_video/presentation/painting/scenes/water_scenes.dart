import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// The sea at sunset: its waves are the reciter's voice.
class SeaScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF3A1B4A), Color(0xFFE8705A));

  @override
  Color get footer => const Color(0xFFFFE6C2);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(24, 80, 312, 262),
    ink: Color(0xFFFFFAF0),
    heard: Color(0xFFFFE1A3),
    largest: 46,
    entrance: WordEntrance.rise,
    shadow: Shadow(color: Color(0xB33A0F3A), blurRadius: 8),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t, v = now.voice;
    const sun = Offset(180, 404);
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 430, const [
          Color(0xFF20133D),
          Color(0xFF7A2C5A),
          Color(0xFFF0745A),
          Color(0xFFFFD08A),
        ]),
      )
      ..drawCircle(
        sun,
        210,
        radial(sun, 210, const [
          Color(0xCCFFF0BE),
          Color(0x40FFBE78),
          Color(0x00FF9664),
        ]),
      )
      ..drawCircle(sun, 44 + v * 3, Paint()..color = const Color(0xFFFFF3CF));
    for (var i = 0; i < 8; i++) {
      final q = i / 7;
      final y = mix(412, 622, math.pow(q, 1.15).toDouble());
      final swell = mix(1.5, 14, q) * (0.3 + 1.15 * v);
      final k = mix(0.06, 0.017, q);
      double wave(double x) =>
          y +
          math.sin(
                x * k + t * mix(0.7, 1.5, q) * (i.isOdd ? 1 : -1) + i * 2.1,
              ) *
              swell +
          math.sin(x * k * 2.3 - t * 1.3 + i) * swell * 0.4;
      final path = Path()..moveTo(0, 640);
      final crest = Path();
      final half = mix(50, 150, q) * (1 + 0.3 * v);
      var begun = false;
      for (var x = 0.0; x <= 360; x += 5) {
        final h = wave(x);
        path.lineTo(x, h);
        if ((x - 180).abs() <= half) {
          begun ? crest.lineTo(x, h) : crest.moveTo(x, h);
          begun = true;
        }
      }
      final depth = math.pow(q, 0.6).toDouble();
      canvas
        ..drawPath(
          path
            ..lineTo(360, 640)
            ..close(),
          vertical(y - 12, y + 60, [
            blend(const Color(0xFFD9657A), const Color(0xFF0B2A4F), depth),
            blend(const Color(0xFF7A3A78), const Color(0xFF04122B), depth),
          ]),
        )
        ..drawPath(
          crest,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = mix(0.6, 1.4, q)
            ..color = Color.fromRGBO(
              255,
              208,
              160,
              (0.25 + 0.5 * clamp01(v)) * mix(1, 0.25, q),
            ),
        );
    }
  }

  @override
  void paintFront(Canvas canvas, Moment now) => canvas.drawRect(
    const Rect.fromLTWH(0, 520, 360, 120),
    vertical(520, 640, const [
      Color(0x0004122B),
      Color(0xCC04122B),
      Color(0xFF04122B),
    ]),
  );
}

/// A window on a wet night: drops run down the glass, the lights behind them out of focus.
class RainScene extends VideoScene {
  final _lights = Specks(5, 26);
  final _drops = Specks(12, 90);
  final _runs = Specks(19, 14);

  static const _colors = [
    Color(0xFFFFB45C),
    Color(0xFFFF7A59),
    Color(0xFF7FD0FF),
    Color(0xFFFFE3A3),
    Color(0xFF6E8BFF),
  ];

  @override
  (Color, Color) get mood => const (Color(0xFF0B1626), Color(0xFF274B66));

  @override
  Color get footer => const Color(0xFFD6E6F2);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 150, 308, 330),
    ink: Color(0xFFFFFFFF),
    heard: Color(0xFFFFD58A),
    largest: 50,
    shadow: Shadow(color: Color(0xF0060D18), blurRadius: 10),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final t = now.t;
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF09121F),
        Color(0xFF18324A),
        Color(0xFF0D1C2C),
      ]),
    );
    for (final (i, s) in _lights.all.indexed) {
      final r = 13 + s.size * 26;
      final at = Offset(
        s.x * 400 - 20 + math.sin(t * 0.13 + s.phase) * 12,
        120 + s.y * 430,
      );
      final glow = 0.16 + 0.12 * math.sin(t * 0.6 + s.phase) + 0.14 * now.voice;
      canvas
        ..drawCircle(
          at,
          r,
          Paint()
            ..color = _colors[i % _colors.length].withValues(
              alpha: clamp01(glow),
            ),
        )
        ..drawCircle(
          at,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = _colors[i % _colors.length].withValues(
              alpha: clamp01(glow * 0.8),
            ),
        );
    }
    canvas.drawRect(filmRect, Paint()..color = const Color(0x33060D18));
    final body = Paint()..color = const Color(0x3DCFE6F7);
    final shine = Paint()..color = const Color(0xA6FFFFFF);
    for (final s in _drops.all) {
      final at = Offset(s.x * 360, (s.y * 660 + t * s.size * 1.6) % 660);
      final r = 0.8 + s.size * 2.3;
      canvas
        ..drawOval(
          Rect.fromCenter(center: at, width: r * 1.7, height: r * 2.2),
          body,
        )
        ..drawCircle(at + Offset(-r * 0.3, -r * 0.4), r * 0.28, shine);
    }
    // A few grow heavy and run, stopping now and then.
    for (final s in _runs.all) {
      final life = (t * (0.10 + s.size * 0.09) + s.phase / tau) % 1;
      final step = life + math.sin(life * 24) * 0.015;
      final x = s.x * 360 + math.sin(life * 11 + s.phase) * 5;
      final y = step * 740 - 50;
      final trail = Path()..moveTo(x, y);
      for (var back = 1; back <= 8; back++) {
        final at = life - back * 0.014;
        trail.lineTo(
          s.x * 360 + math.sin(at * 11 + s.phase) * 5,
          y - back * 10.5,
        );
      }
      canvas
        ..drawPath(
          trail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.2
            ..color = const Color(0x24DDEFFB),
        )
        ..drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 5.4, height: 7.6),
          Paint()..color = const Color(0x8CD6EBFA),
        )
        ..drawCircle(Offset(x - 1, y - 1.6), 1, shine);
    }
  }
}

/// Still water: each word falls into it and the rings go out.
class RipplesScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF05262E), Color(0xFF1C7C7D));

  @override
  Color get footer => const Color(0xFFD5F4EE);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 130, 308, 330),
    ink: Color(0xFFF7FFFC),
    heard: Color(0xFFFFE6A0),
    largest: 50,
    entrance: WordEntrance.settle,
    shadow: Shadow(color: Color(0xB3022028), blurRadius: 8),
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas
      ..drawRect(
        filmRect,
        vertical(0, 640, const [
          Color(0xFF0A3B44),
          Color(0xFF1C7C7D),
          Color(0xFF0B4650),
          Color(0xFF03202A),
        ]),
      )
      ..drawCircle(
        const Offset(180, 250),
        330,
        radial(const Offset(180, 250), 330, [
          Color.fromRGBO(190, 255, 236, 0.16 + 0.14 * now.voice),
          const Color(0x0096F0DC),
        ]),
      );
    // Light in folds on the water.
    final fold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 13; i++) {
      final path = Path();
      for (var x = -6.0; x <= 366; x += 8) {
        final y =
            i * 52 +
            math.sin(x * 0.021 + now.t * 0.42 + i * 1.7) * 13 +
            math.sin(x * 0.047 - now.t * 0.3 + i) * 6;
        x < 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        fold..color = Color.fromRGBO(200, 255, 240, i.isEven ? 0.10 : 0.06),
      );
    }
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    final ring = Paint()..style = PaintingStyle.stroke;
    for (final word in layer.page(now.timeline.pageAt(now.t))) {
      if (word.word.isNumber) continue;
      final since = now.t - word.word.from;
      if (since < 0 || since > 3.2) continue;
      for (var i = 0; i < 3; i++) {
        final age = since - i * 0.32;
        if (age <= 0) continue;
        final p = age / 2.8;
        if (p >= 1) continue;
        canvas.drawOval(
          Rect.fromCenter(
            center: word.at,
            width: 30 + easeOut(p) * 250,
            height: (30 + easeOut(p) * 250) * 0.62,
          ),
          ring
            ..strokeWidth = mix(1.8, 0.4, p)
            ..color = Color.fromRGBO(225, 255, 246, 0.42 * (1 - p) * (1 - p)),
        );
      }
    }
    layer.paint(canvas, now.t);
  }
}
