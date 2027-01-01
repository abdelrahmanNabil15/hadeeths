import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

const _paper = Color(0xFFF2ECDF);

/// The camera travels over a written page, from word to word, and draws back to show it all.
class JourneyScene extends VideoScene {
  ui.Image? _pattern;

  @override
  (Color, Color) get mood => const (Color(0xFF6F5A3A), Color(0xFF2F4A4C));

  @override
  Color get footer => const Color(0xFF13474F);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 130, 308, 330),
    ink: Color(0xFF0D3940),
    heard: Color(0xFFC23B1E),
    largest: 34,
    leading: 1.15,
  );

  (Offset, double, double) _camera(Moment now, List<PlacedWord> page) {
    final i = now.timeline.pageAt(now.t);
    final shown = now.timeline.pages[i];
    final end = page.lastWhere((w) => !w.word.isNumber).word.to;
    var x = 0.0, y = 0.0, sum = 0.0;
    for (var j = -10; j <= 10; j++) {
      final at = now.t + j * 0.06 + 0.12;
      var k = 0;
      while (k < page.length - 1 && at > page[k + 1].word.from) {
        k++;
      }
      final weight = math.exp(-j * j / 35);
      x += page[k].at.dx * weight;
      y += page[k].at.dy * weight;
      sum += weight;
    }
    final last = i == now.timeline.pages.length - 1;
    final pull = last ? ease((now.t - end - 0.05) / 1.5) : 0.0;
    // A new page is met from a little further off.
    final arrive = i == 0 ? 1.0 : ease((now.t - shown.from) / 0.7);
    final near = mix(1.7, 2.15 + 0.1 * math.sin(now.t * 0.5), arrive);
    final zoom = math.exp(mix(math.log(near), 0, pull));
    return (
      Offset.lerp(Offset(x / sum, y / sum), const Offset(180, 320), pull)!,
      zoom,
      pull,
    );
  }

  void _through(
    Canvas canvas,
    Moment now,
    (Offset, double, double) camera,
    double depth,
    VoidCallback draw,
  ) {
    final (at, zoom, pull) = camera;
    canvas
      ..save()
      ..translate(180, 320)
      ..scale(mix(1, zoom, depth))
      ..rotate(math.sin(now.t * 0.35) * 0.022 * (1 - pull))
      ..translate(-mix(180, at.dx, depth), -mix(320, at.dy, depth));
    draw();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Moment now) =>
      canvas.drawRect(filmRect, Paint()..color = _paper);

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    final page = layer.page(now.timeline.pageAt(now.t));
    final camera = _camera(now, page);
    final pattern = _pattern ??= still(60, 60, 3, (canvas) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x2B146E78);
      for (final at in const [
        Offset(30, 30),
        Offset(-30, 30),
        Offset(90, 30),
        Offset(30, -30),
        Offset(30, 90),
      ]) {
        canvas
          ..drawPath(khatam(at, 33), line)
          ..drawPath(khatam(at, 14), line);
      }
    });
    _through(canvas, now, camera, 0.55, () {
      canvas.drawRect(
        const Rect.fromLTRB(-240, -240, 600, 880),
        Paint()
          ..shader = ui.ImageShader(
            pattern,
            TileMode.repeated,
            TileMode.repeated,
            (Matrix4.identity()..scaleByDouble(1 / 3, 1 / 3, 1, 1)).storage,
            filterQuality: FilterQuality.medium,
          ),
      );
    });
    final pull = camera.$3;
    _through(canvas, now, camera, 1, () {
      final rule = Paint()
        ..strokeWidth = 0.6
        ..color = const Color(0x66BE4628);
      for (final y in {for (final word in page) word.at.dy}) {
        canvas.drawLine(Offset(22, y + 26), Offset(338, y + 26), rule);
      }
      for (final word in page) {
        final shown = clamp01(WordLayer.written(word.word, now.t));
        if (shown <= 0) continue;
        final wide = word.width + 22;
        canvas
          ..save()
          ..clipRect(
            Rect.fromLTRB(
              word.at.dx + wide / 2 - wide * shown,
              word.at.dy - 80,
              word.at.dx + wide / 2 + 2,
              word.at.dy + 80,
            ),
          );
        word.paintSharp(
          canvas,
          heard: WordLayer.heardAt(word.word, now.t) * (1 - pull) > 0.5,
        );
        canvas.restore();
      }
    });
    canvas
      ..drawRect(
        filmRect,
        radial(const Offset(180, 320), 390, [
          const Color(0x00F2ECDF),
          const Color(0x1FECE2CD),
          Color.fromRGBO(120, 80, 40, 0.16 + 0.3 * (1 - pull)),
        ]),
      )
      ..drawRect(
        const Rect.fromLTWH(0, 530, 360, 110),
        vertical(530, 640, const [
          Color(0x00F2ECDF),
          Color(0xF2F2ECDF),
          _paper,
        ]),
      );
  }

  @override
  void dispose() => _pattern?.dispose();
}

/// An old manuscript whose gilded border draws itself while the verse is written.
class ManuscriptScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF7A5B2E), Color(0xFF1F4A5A));

  @override
  Color get footer => const Color(0xFF6B4A1C);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(56, 130, 248, 350),
    ink: Color(0xFF1C1710),
    heard: Color(0xFFA5371B),
    largest: 42,
    entrance: WordEntrance.sweep,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFFF3E7CB))
      ..drawRect(
        filmRect,
        radial(const Offset(180, 300), 430, const [
          Color(0x00F3E7CB),
          Color(0x14C99A55),
          Color(0x708A5A24),
        ]),
      );
    const outer = Rect.fromLTRB(20, 44, 340, 556);
    final drawn = easeOut(now.t / 2.4 + 0.12);
    void border(Rect rect, double width, Color color) {
      final path = Path()..addRect(rect);
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * drawn),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color,
        );
      }
    }

    border(outer, 1.2, const Color(0xFF9A6B1E));
    border(outer.deflate(11), 17, const Color(0xFF1F4A5A));
    border(outer.deflate(3), 2.4, const Color(0xFFD9A63E));
    border(outer.deflate(21), 2.4, const Color(0xFFD9A63E));
    border(outer.deflate(26), 0.8, const Color(0xFF9A6B1E));
    // Gold flowers along the blue band.
    final flower = Paint()..color = const Color(0xFFE7BE62);
    final heart = Paint()..color = const Color(0xFFB5432A);
    final band = outer.deflate(11);
    final places = [
      for (var i = 0; i <= 10; i++) ...[
        Offset(band.left + band.width * i / 10, band.top),
        Offset(band.left + band.width * i / 10, band.bottom),
      ],
      for (var i = 1; i < 16; i++) ...[
        Offset(band.left, band.top + band.height * i / 16),
        Offset(band.right, band.top + band.height * i / 16),
      ],
    ];
    for (final (i, at) in places.indexed) {
      final p = easeOut((now.t - 0.3 - (i % 16) * 0.09) / 0.8 + 0.15);
      if (p <= 0) continue;
      final beat = 1 + 0.12 * now.voice;
      canvas
        ..drawPath(khatam(at, 6.4 * p * beat, now.t * 0.1), flower)
        ..drawCircle(at, 1.9 * p, heart);
    }
  }
}

/// Gold letters on black, a light passing over them.
class GoldLeafScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF0A0A0C), Color(0xFF4A3510));

  @override
  Color get footer => const Color(0xFFC9A555);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(22, 120, 316, 370),
    ink: Color(0xFFE9BE62),
    heard: Color(0xFFFFF0C2),
    largest: 48,
    entrance: WordEntrance.sweep,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas
      ..drawRect(filmRect, Paint()..color = const Color(0xFF08080A))
      ..drawRect(
        filmRect,
        radial(const Offset(180, 300), 360, [
          Color.fromRGBO(96, 68, 22, 0.35 + 0.2 * now.voice),
          const Color(0x0008080A),
        ]),
      );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x3DD9A63E);
    canvas
      ..drawPath(khatam(const Offset(180, 305), 200, now.t * 0.02), line)
      ..drawPath(khatam(const Offset(180, 305), 262, -now.t * 0.015), line);
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    canvas.saveLayer(filmRect, Paint());
    layer.paint(canvas, now.t);
    // The light lies on the letters only.
    final x = ((now.t * 0.2) % 1.6 - 0.3) * 520;
    canvas
      ..drawRect(
        filmRect,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.linear(
            Offset(x - 60, 0),
            Offset(x + 60, 40),
            const [Color(0x00FFFFFF), Color(0xD9FFFBEA), Color(0x00FFFFFF)],
            const [0, 0.5, 1],
          ),
      )
      ..restore();
  }
}

/// One word at a time, as large as the screen allows.
class OneWordScene extends VideoScene {
  final _large = <VideoWord, PlacedWord>{};

  @override
  (Color, Color) get mood => const (Color(0xFF10302A), Color(0xFFB4492C));

  @override
  Color get footer => const Color(0xFFF7E8CE);

  static const _grounds = [
    Color(0xFF10302A),
    Color(0xFF8C2F1D),
    Color(0xFF17294D),
    Color(0xFF5A2342),
    Color(0xFF8A5A14),
  ];

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(20, 200, 320, 190),
    ink: Color(0xFFFFF6E4),
    heard: Color(0xFFFFF6E4),
    largest: 104,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final page = now.timeline.pageAt(now.t);
    final into = ease((now.t - now.timeline.pages[page].from) / 0.6);
    Color ground(int i) => _grounds[i % _grounds.length];
    canvas.drawRect(
      filmRect,
      Paint()
        ..color = page == 0
            ? ground(0)
            : blend(ground(page - 1), ground(page), into),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x24FFF6E4);
    for (var i = 0; i < 6; i++) {
      canvas.drawPath(
        khatam(
          const Offset(180, 300),
          70 + i * 62 + 18 * now.voice * (1 + i * 0.3),
          now.t * 0.03 * (i.isEven ? 1 : -1),
        ),
        line,
      );
    }
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    final words = [
      for (final word in now.timeline.words)
        if (!word.isNumber) word,
    ];
    // Words said quickly stand together, so that each can be read.
    var at = 0;
    while (at < words.length - 1 && now.t >= words[at + 1].from - 0.08) {
      at++;
    }
    final word = words[at];
    if (now.t < word.from - 0.1 && at == 0) return;
    final placed = _large[word] ??= layer
        .place([word], layer.style.room, largest: layer.style.largest)
        .single;
    final p = easeOut((now.t - word.from + 0.08) / 0.35);
    placed.paint(canvas, alpha: ease(p * 1.4), scale: mix(0.86, 1, p));
    // The whole verse below, small, so that no word is seen without it.
    for (final small in _verse(layer, now)) {
      final heard = small.word == word;
      small.paint(canvas, alpha: heard ? 1 : 0.55);
    }
  }

  final _small = <int, List<PlacedWord>>{};

  List<PlacedWord> _verse(WordLayer layer, Moment now) {
    final page = now.timeline.pageAt(now.t);
    return _small[page] ??= layer.place(
      now.timeline.pages[page].words,
      const Rect.fromLTWH(34, 430, 292, 110),
      largest: 20,
      smallest: 11,
    );
  }

  @override
  void dispose() {
    for (final word in [..._large.values, ..._small.values.expand((w) => w)]) {
      word.dispose();
    }
  }
}

/// Letters cut into stone, the light moving round them.
class CarvedScene extends VideoScene {
  final _grain = Specks(41, 420);
  ui.Image? _stone;

  @override
  (Color, Color) get mood => const (Color(0xFF8A7D6A), Color(0xFF4A4034));

  @override
  Color get footer => const Color(0xFF2B2117);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(34, 130, 292, 350),
    ink: Color(0xFF3B2F22),
    heard: Color(0xFF7E2A10),
    largest: 50,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    final stone = _stone ??= still(360, 640, 1.5, (canvas) {
      canvas.drawRect(filmRect, Paint()..color = const Color(0xFFCDBFA6));
      for (final s in _grain.all) {
        canvas.drawCircle(
          Offset(s.x * 360, s.y * 640),
          0.5 + s.size * 1.6,
          Paint()
            ..color = s.phase > math.pi
                ? const Color(0x24FFFFFF)
                : const Color(0x1F6B563A),
        );
      }
      final frame = Path()
        ..moveTo(18, 560)
        ..lineTo(18, 190)
        ..cubicTo(18, 100, 110, 88, 180, 42)
        ..cubicTo(250, 88, 342, 100, 342, 190)
        ..lineTo(342, 560)
        ..close();
      canvas
        ..drawPath(
          frame,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..color = const Color(0x40594630),
        )
        ..drawPath(
          frame.shift(const Offset(1.2, 1.4)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xA6FFF6E2),
        );
    });
    final sun = Offset(180 + math.cos(now.t * 0.18) * 190, 120);
    canvas
      ..drawImageRect(
        stone,
        Rect.fromLTWH(0, 0, stone.width.toDouble(), stone.height.toDouble()),
        filmRect,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(
        filmRect,
        radial(sun, 520, const [
          Color(0x66FFF3D8),
          Color(0x1A8A6A40),
          Color(0x8C3A2A18),
        ]),
      );
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    // A bright edge on the side away from the light, and the cut itself over it.
    final side = -math.cos(now.t * 0.18);
    canvas
      ..saveLayer(
        filmRect,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0xCCFFF8E6),
            BlendMode.srcIn,
          ),
      )
      ..translate(side * 1.1, 1.3);
    layer.paint(canvas, now.t);
    canvas.restore();
    layer.paint(canvas, now.t);
  }

  @override
  void dispose() => _stone?.dispose();
}

/// Ink on deep blue paper, blooming where the pen touches.
class NightInkScene extends VideoScene {
  @override
  (Color, Color) get mood => const (Color(0xFF0E1B3D), Color(0xFF2B4C8C));

  @override
  Color get footer => const Color(0xFFBFD0F5);

  @override
  WordStyle get words => const WordStyle(
    room: Rect.fromLTWH(26, 130, 308, 350),
    ink: Color(0xFFEAF1FF),
    heard: Color(0xFF9CC4FF),
    largest: 50,
    entrance: WordEntrance.sweep,
  );

  @override
  void paint(Canvas canvas, Moment now) {
    canvas.drawRect(
      filmRect,
      vertical(0, 640, const [
        Color(0xFF0A1430),
        Color(0xFF16295A),
        Color(0xFF0B1636),
      ]),
    );
    for (var i = 0; i < 7; i++) {
      final at = Offset(
        180 + math.cos(now.t * 0.11 + i * 1.9) * (60 + i * 22),
        310 + math.sin(now.t * 0.14 + i * 2.6) * (110 + i * 22),
      );
      final r = 120.0 + 26 * math.sin(now.t * 0.2 + i);
      canvas.drawCircle(
        at,
        r,
        radial(at, r, [
          (i.isEven ? const Color(0xFF3E6FD6) : const Color(0xFF6A3FB0))
              .withValues(alpha: 0.16 + 0.1 * now.voice),
          const Color(0x003E6FD6),
        ]),
      );
    }
  }

  @override
  void paintWords(Canvas canvas, Moment now, WordLayer layer) {
    for (final word in layer.page(now.timeline.pageAt(now.t))) {
      final p = (now.t - word.word.from) / 1.6;
      if (p <= 0 || p >= 1 || word.word.isNumber) continue;
      final r = 20 + easeOut(p) * (word.width * 0.7 + 24);
      canvas.drawCircle(
        word.at,
        r,
        radial(word.at, r, [
          Color.fromRGBO(130, 175, 255, 0.34 * (1 - p)),
          const Color(0x0082AFFF),
        ]),
      );
    }
    layer.paint(canvas, now.t);
  }
}
