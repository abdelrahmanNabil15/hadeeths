import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';
import 'package:mynewapp/features/home/presentation/widgets/home_sky.dart';

/// What is written on a card, already in the language of the card.
@immutable
class GreetingText {
  const GreetingText({
    required this.title,
    required this.direction,
    required this.appName,
    this.line,
    this.to,
    this.from,
  });

  final String title;
  final TextDirection direction;
  final String appName;

  /// A second line under the title.
  final String? line;
  final String? to;
  final String? from;

  @override
  bool operator ==(Object other) =>
      other is GreetingText &&
      other.title == title &&
      other.direction == direction &&
      other.appName == appName &&
      other.line == line &&
      other.to == to &&
      other.from == from;

  @override
  int get hashCode => Object.hash(title, direction, appName, line, to, from);
}

/// The card as an image three times its logical size. Always the same, whatever the phone's
/// theme, text size and screen.
Future<Uint8List> greetingPng(
  GreetingDesign design,
  GreetingFormat format,
  GreetingText text,
) async {
  const scale = 3.0;
  final size = Size(format.width, format.height);
  final recorder = ui.PictureRecorder();
  GreetingCardPainter(
    design: design,
    text: text,
  ).paint(Canvas(recorder)..scale(scale), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (size.width * scale).round(),
    (size.height * scale).round(),
  );
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Where the words go on a design and in which colours.
class _Lettering {
  const _Lettering({
    required this.top,
    required this.bottom,
    required this.title,
    required this.words,
    this.width = 292,
    this.size = 62,
    this.shadow = false,
    this.foot = 0.93,
    this.plate,
  });

  /// The room for the words, as shares of the height; more words than fit are drawn smaller.
  final double top;
  final double bottom;

  /// Top to bottom through the title.
  final List<Color> title;
  final Color words;
  final double width;
  final double size;
  final bool shadow;

  /// The app's name, as a share of the height.
  final double foot;

  /// Cloth under the app's name, where the picture is busy.
  final Color? plate;
}

/// Paints a whole card on a field 360 wide (other widths are scaled).
class GreetingCardPainter extends CustomPainter {
  const GreetingCardPainter({required this.design, required this.text});

  final GreetingDesign design;
  final GreetingText text;

  static const _gold = [
    Color(0xFFFFF3C8),
    Color(0xFFF3CC72),
    Color(0xFFD59B3A),
    Color(0xFFF7DE98),
  ];
  static const _cream = Color(0xFFFFF7E4);

  /// How much taller than the card its sky is, so the city stands near the card's foot.
  static const _lowHorizon = 1.1;

  /// Two colours of the design, for what lies behind the card on the page.
  static (Color, Color) mood(GreetingDesign design) => switch (design) {
    GreetingDesign.lanterns => (
      const Color(0xFF0B1638),
      const Color(0xFF3B2A5C),
    ),
    GreetingDesign.arches => (const Color(0xFF0B3340), const Color(0xFF8A4B3C)),
    GreetingDesign.tent => (const Color(0xFF0B3F33), const Color(0xFF6E1F18)),
    GreetingDesign.crescent => (
      const Color(0xFF06382C),
      const Color(0xFF0C5B45),
    ),
    GreetingDesign.glass => (const Color(0xFF1B1430), const Color(0xFF6B2140)),
    GreetingDesign.sunset => (const Color(0xFF2B2A5C), const Color(0xFFA8553F)),
    GreetingDesign.ivory => (const Color(0xFF6D5B3A), const Color(0xFF2F4A3E)),
    GreetingDesign.light => (const Color(0xFF07080F), const Color(0xFF3A2A12)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 360;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(k);
    final field = Size(360, size.height / k);
    final story = field.height > 540;
    final lettering = switch (design) {
      GreetingDesign.lanterns => _lanterns(canvas, field, story),
      GreetingDesign.arches => _arches(canvas, field, story),
      GreetingDesign.tent => _tent(canvas, field, story),
      GreetingDesign.crescent => _crescent(canvas, field, story),
      GreetingDesign.glass => _glass(canvas, field, story),
      GreetingDesign.sunset => _sunset(canvas, field, story),
      GreetingDesign.ivory => _ivory(canvas, field, story),
      GreetingDesign.light => _light(canvas, field, story),
    };
    _write(canvas, field, lettering);
    canvas.restore();
  }

  @override
  bool shouldRepaint(GreetingCardPainter old) =>
      old.design != design || old.text != text;

  // --- The words ---------------------------------------------------------------------------

  void _write(Canvas canvas, Size size, _Lettering l) {
    final arabic = text.direction == TextDirection.rtl;
    TextPainter layout(String value, TextStyle style, {int lines = 1}) =>
        TextPainter(
          text: TextSpan(text: value, style: style),
          textDirection: text.direction,
          textAlign: TextAlign.center,
          maxLines: lines,
          ellipsis: '…',
        )..layout(maxWidth: l.width);

    // The title is as large as fits its line.
    TextStyle style(double size, {Paint? paint}) => TextStyle(
      fontFamily: AppFonts.reading,
      fontFamilyFallback: const [AppFonts.ui],
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: arabic ? 1.45 : 1.12,
      foreground: paint,
      shadows: l.shadow
          ? const [Shadow(color: Color(0x99000000), blurRadius: 14)]
          : null,
    );
    var fontSize = l.size;
    final probe = TextPainter(
      text: TextSpan(text: text.title, style: style(fontSize)),
      textDirection: text.direction,
    )..layout();
    if (probe.width > l.width) fontSize *= l.width / probe.width;
    final titleHeight = probe.height * fontSize / l.size;
    probe.dispose();

    TextStyle small(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: size,
      height: 1.5,
      fontWeight: weight,
      color: l.words,
      shadows: l.shadow
          ? const [Shadow(color: Color(0x99000000), blurRadius: 8)]
          : null,
    );
    final to = text.to == null
        ? null
        : layout(text.to!, small(17, FontWeight.w700));
    final line = text.line == null
        ? null
        : layout(text.line!, small(17, FontWeight.w600), lines: 2);
    final from = text.from == null
        ? null
        : layout(text.from!, small(15.5, FontWeight.w700));

    const gap = 6.0, rule = 26.0;
    final height =
        (to == null ? 0 : to.height + gap) +
        titleHeight +
        (line == null ? 0 : line.height + gap) +
        (from == null ? 0 : from.height + rule);
    final room = size.height * (l.bottom - l.top);
    final fit = math.min(1.0, room / height);
    canvas
      ..save()
      ..translate(size.width / 2, size.height * (l.top + l.bottom) / 2)
      ..scale(fit)
      ..translate(-size.width / 2, 0);
    var y = -height / 2;
    void put(TextPainter painter) {
      painter.paint(canvas, Offset((size.width - painter.width) / 2, y));
      y += painter.height;
      painter.dispose();
    }

    if (to != null) {
      put(to);
      y += gap;
    }
    put(
      layout(
        text.title,
        style(
          fontSize,
          paint: Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, y + titleHeight * 0.16),
              Offset(0, y + titleHeight * 0.9),
              l.title,
              [
                for (var i = 0; i < l.title.length; i++)
                  i / (l.title.length - 1),
              ],
            ),
        ),
      ),
    );
    if (line != null) {
      y += gap;
      put(line);
    }
    if (from != null) {
      final m = y + rule / 2 + 1;
      final ink = Paint()
        ..strokeWidth = 1
        ..color = l.words.withValues(alpha: 0.55);
      canvas
        ..drawLine(Offset(140, m), Offset(172, m), ink)
        ..drawLine(Offset(188, m), Offset(220, m), ink)
        ..drawPath(
          _star(Offset(180, m), 8, 4.6, 2.4),
          Paint()..color = l.words.withValues(alpha: 0.85),
        );
      y += rule;
      put(from);
    }
    canvas.restore();
    final name = layout(
      text.appName,
      TextStyle(
        fontFamily: AppFonts.reading,
        fontFamilyFallback: const [AppFonts.ui],
        fontSize: 15,
        color: l.words.withValues(alpha: 0.75),
      ),
    );
    if (l.plate case final plate?) {
      canvas.patch(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(size.width / 2, size.height * l.foot + 1),
              width: name.width + 34,
              height: 26,
            ),
            const Radius.circular(13),
          ),
        ),
        plate,
        edge: const Color(0xFFD9A648),
      );
    }
    name.paint(
      canvas,
      Offset(
        (size.width - name.width) / 2,
        size.height * l.foot - name.height / 2,
      ),
    );
    name.dispose();
  }

  // --- Pieces ------------------------------------------------------------------------------

  static Path _star(
    Offset c,
    int points,
    double r,
    double inner, [
    double turn = 0,
  ]) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = -math.pi / 2 + turn + i * math.pi / points;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : inner);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static void _fill(Canvas canvas, Size size, List<Color> colors) =>
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            colors,
            [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
          ),
      );

  /// A lantern [width] wide hanging from the top edge at [x], its ring at [y].
  static void _hang(
    Canvas canvas,
    FanousShape shape,
    double x,
    double y,
    double width, {
    double from = 0,
    double glow = 1,
    double tilt = 0,
  }) {
    final scale = width / Fanous.size.width;
    canvas
      ..save()
      ..translate(x, from)
      ..rotate(tilt)
      ..drawLine(
        Offset.zero,
        Offset(0, y - from + 2 * scale),
        Paint()
          ..color = const Color(0xFFDDB468)
          ..strokeWidth = math.max(1, 1.5 * scale),
      )
      ..translate(0, y - from)
      ..scale(scale);
    if (glow > 0) {
      Fanous.paintGlow(canvas, Fanous.flame, 140, strength: glow);
    }
    Fanous.paint(canvas, shape);
    canvas.restore();
  }

  static void _stars(Canvas canvas, Size size, double to, {int seed = 3}) {
    final r = math.Random(seed);
    for (var i = 0; i < 90; i++) {
      final c = Offset(r.nextDouble() * size.width, r.nextDouble() * to);
      final big = r.nextDouble();
      canvas.drawCircle(
        c,
        big > 0.93 ? 1.3 : 0.6 + big * 0.4,
        Paint()
          ..color = const Color(
            0xFFFFF4DC,
          ).withValues(alpha: 0.3 + r.nextDouble() * 0.6),
      );
      // Clear of the words in the middle.
      if (big > 0.9 && (c.dx < 44 || c.dx > 316)) {
        canvas.drawPath(
          _star(c, 4, 6, 0.9),
          Paint()..color = const Color(0xCCFFF1CC),
        );
      }
    }
  }

  static Path _moonPath(Offset c, double r, {double tilt = 0.55}) =>
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        Path()..addOval(
          Rect.fromCircle(
            center: c + Offset(math.cos(-tilt), math.sin(-tilt)) * r * 0.4,
            radius: r * 0.8,
          ),
        ),
      );

  /// A crescent of beaten gold, lit from the upper left.
  static void _goldMoon(Canvas canvas, Offset c, double r) {
    final moon = _moonPath(c, r);
    final box = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawPath(
        moon.shift(Offset(r * 0.04, r * 0.09)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.1),
      )
      ..drawPath(
        moon,
        Paint()
          ..shader = ui.Gradient.linear(
            box.topLeft,
            box.bottomRight,
            const [
              Color(0xFFFFF6CF),
              Color(0xFFF2C966),
              Color(0xFFB67A22),
              Color(0xFFF6DA8E),
              Color(0xFFA36A1B),
            ],
            const [0, 0.28, 0.58, 0.78, 1],
          ),
      )
      ..save()
      ..clipPath(moon)
      ..drawCircle(
        c + Offset(r * 0.03, r * 0.03),
        r * 0.965,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.035
          ..color = const Color(0xB3FFF7D9),
      )
      ..restore();
  }

  /// Interlaced eight-point stars, line only.
  static void _lattice(Canvas canvas, Size size, double cell, Color color) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = color;
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        final c = Offset(x, y);
        canvas
          ..drawPath(_star(c, 8, cell * 0.36, cell * 0.275, math.pi / 8), line)
          ..drawPath(
            _star(c + Offset(cell / 2, cell / 2), 4, cell * 0.36, cell * 0.15),
            line,
          );
      }
    }
  }

  static void _garland(Canvas canvas, double y, double sag, {int seed = 0}) {
    double at(double t) => y + sag * 4 * t * (1 - t);
    final cord = Path()..moveTo(-4, at(0));
    for (var i = 1; i <= 30; i++) {
      cord.lineTo(368 * i / 30, at(i / 30));
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xCCE9D3A2),
    );
    const colors = [
      Fanous.amber,
      Color(0xFFE8475A),
      Color(0xFF2FBF86),
      Color(0xFF5B92F0),
    ];
    for (var i = 1; i < 14; i++) {
      final c = Offset(360 * i / 14, at(i / 14) + 7);
      final color = colors[(i + seed) % 4];
      Fanous.paintGlow(canvas, c, 18, color: color);
      canvas
        ..drawRect(
          Rect.fromCenter(center: c.translate(0, -5), width: 3, height: 4),
          Paint()..color = const Color(0xFF6B4A1C),
        )
        ..drawOval(
          Rect.fromCenter(center: c, width: 6, height: 8),
          Paint()..color = Color.lerp(color, Colors.white, 0.5)!,
        );
    }
  }

  // --- The designs -------------------------------------------------------------------------

  /// A night over the city, its lanterns lit.
  _Lettering _lanterns(Canvas canvas, Size size, bool story) {
    SkyPainter(
      moment: SkyMoment.byClock(DateTime.utc(2027, 2, 10, 23)),
      moon: null,
      rtl: true,
      ground: const Color(0xFF15110F),
    ).paint(canvas, Size(size.width, size.height * _lowHorizon));
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(180, size.height * 0.28),
          size.height * 0.6,
          const [Color(0x4D6B4BC0), Color(0x006B4BC0)],
        ),
    );
    _stars(canvas, size, size.height * 0.6);
    final s = story ? 1.25 : 1.0;
    _hang(canvas, FanousShape.star, 100, 64 * s, 58 * s, glow: 0.7, tilt: 0.03);
    _hang(canvas, FanousShape.star, 268, 40 * s, 50 * s, glow: 0.7);
    _hang(canvas, FanousShape.melon, 36, 26 * s, 66 * s, tilt: -0.03);
    _hang(canvas, FanousShape.melon, 326, 74 * s, 66 * s, tilt: 0.02);
    _hang(canvas, FanousShape.classic, 180, 16 * s, 102 * s);
    return _Lettering(
      top: story ? 0.4 : 0.415,
      bottom: story ? 0.79 : 0.765,
      title: _gold,
      words: _cream,
      shadow: true,
      foot: 0.968,
      size: story ? 66 : 52,
    );
  }

  /// Arches cut from paper, one behind the other, opening on a dawn.
  _Lettering _arches(Canvas canvas, Size size, bool story) {
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(180, h * 0.42),
          h * 0.62,
          const [Color(0xFFFFE9BE), Color(0xFFF9B98A), Color(0xFFD9786A)],
          const [0, 0.45, 1],
        ),
    );
    Path arch(double inset, double top) {
      final l = inset, r = 360 - inset, w = (r - l) / 2;
      final spring = top + w * 0.95;
      return Path()
        ..moveTo(l, h + 4)
        ..lineTo(l, spring)
        ..cubicTo(l, top + w * 0.36, 180 - w * 0.24, top + w * 0.24, 180, top)
        ..cubicTo(180 + w * 0.24, top + w * 0.24, r, top + w * 0.36, r, spring)
        ..lineTo(r, h + 4)
        ..close();
    }

    const papers = [
      Color(0xFFE79A74),
      Color(0xFFB9605B),
      Color(0xFF5E4A63),
      Color(0xFF1D5561),
      Color(0xFF0D3440),
    ];
    final top = story ? 26.0 : 12.0;
    for (var i = 0; i < papers.length; i++) {
      final k = papers.length - 1 - i;
      final sheet = Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTRB(-20, -20, 380, h + 20)),
        arch(12.0 + k * 13, top + k * (story ? 25 : 19)),
      );
      canvas
        ..drawPath(
          sheet.shift(const Offset(0, 4)),
          Paint()
            ..color = const Color(0x73000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        )
        ..drawPath(sheet, Paint()..color = papers[i])
        ..drawPath(
          sheet,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0x40FFFFFF),
        );
    }
    canvas
      ..save()
      ..clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          arch(12, top),
        ),
      );
    _lattice(canvas, size, 34, const Color(0x40F3CC72));
    canvas.restore();
    canvas.drawPath(
      arch(12, top),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFF3CC72),
    );
    final hook = top + 4 * (story ? 25 : 19);
    _hang(
      canvas,
      FanousShape.classic,
      180,
      hook + (story ? 42 : 14),
      story ? 98 : 74,
      from: hook,
      glow: 0.9,
    );
    // The far city, pale in the dawn.
    canvas
      ..save()
      ..clipPath(arch(64, hook));
    final far = Paint()..color = const Color(0x59A5484A);
    for (final (x, w, t) in [
      (70.0, 34.0, 40.0),
      (112.0, 9.0, 88.0),
      (128.0, 44.0, 52.0),
      (196.0, 40.0, 46.0),
      (246.0, 9.0, 96.0),
      (262.0, 40.0, 36.0),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, h - t, w, t + 4),
          topLeft: Radius.circular(w / 2),
          topRight: Radius.circular(w / 2),
        ),
        far,
      );
    }
    canvas.restore();
    return _Lettering(
      top: story ? 0.535 : 0.5,
      bottom: story ? 0.8 : 0.86,
      title: const [Color(0xFF7A1F2A), Color(0xFF4A1230)],
      words: const Color(0xFF4A1A2C),
      width: 212,
      size: story ? 54 : 46,
      foot: 0.955,
    );
  }

  /// The ceiling of a tent, the words on its plain cotton centre.
  _Lettering _tent(Canvas canvas, Size size, bool story) {
    const cloth = ClothColors.light;
    const scale = 1.95;
    final c = Offset(180, size.height * (story ? 0.47 : 0.49));
    canvas
      ..save()
      ..scale(scale);
    TentPainter(
      cy: c.dy / scale,
      cloth: cloth,
      ornament: TentOrnament.rosette,
    ).paint(canvas, Size(360 / scale, size.height / scale + 60));
    canvas.restore();
    if (story) {
      paintValance(canvas, cloth, 360, 24, size: 1.2);
      _hang(canvas, FanousShape.classic, 52, 84, 66, from: 40, glow: 0.8);
      _hang(canvas, FanousShape.melon, 308, 84, 66, from: 40, glow: 0.8);
    }
    return _Lettering(
      top: story ? 0.31 : 0.3,
      bottom: story ? 0.63 : 0.68,
      title: const [Color(0xFFB23A2D), Color(0xFF7A1F18)],
      words: const Color(0xFF17483A),
      width: 206,
      size: 48,
      foot: 0.945,
      plate: cloth.cream,
    );
  }

  /// One great crescent on emerald.
  _Lettering _crescent(Canvas canvas, Size size, bool story) {
    _fill(canvas, size, const [
      Color(0xFF0C5B45),
      Color(0xFF07402F),
      Color(0xFF03231B),
    ]);
    _lattice(canvas, size, 60, const Color(0x1FF3CC72));
    final c = Offset(172, size.height * (story ? 0.31 : 0.32));
    final r = story ? 112.0 : 92.0;
    Fanous.paintGlow(
      canvas,
      c.translate(20, 0),
      r * 2.1,
      strength: 0.75,
      color: const Color(0xFFFFE3A0),
    );
    _goldMoon(canvas, c, r);
    // The lantern hangs from the upper horn, inside the crescent's curve.
    _hang(
      canvas,
      FanousShape.classic,
      c.dx + r * 0.21,
      c.dy - r * 0.6,
      r * 0.56,
      from: c.dy - r * 0.96,
    );
    for (final (dx, dy, s) in [
      (1.18, -0.75, 9.0),
      (1.34, 0.1, 6.0),
      (-1.15, -0.85, 7.0),
      (-1.3, 0.55, 5.0),
    ]) {
      canvas.drawPath(
        _star(c + Offset(dx * r, dy * r), 4, s, s * 0.22),
        Paint()..color = const Color(0xFFFBE7AE),
      );
    }
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFD9A94C);
    for (final (inset, radius) in [(13.0, 24.0), (18.0, 20.0)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          Radius.circular(radius),
        ),
        frame..strokeWidth = inset == 13 ? 1.6 : 0.7,
      );
    }
    return _Lettering(
      top: story ? 0.5 : 0.545,
      bottom: story ? 0.87 : 0.875,
      title: _gold,
      words: _cream,
      size: story ? 66 : 54,
      foot: story ? 0.925 : 0.915,
    );
  }

  /// Coloured glass set in plaster, the sun behind it.
  _Lettering _glass(Canvas canvas, Size size, bool story) {
    final h = size.height;
    _fill(canvas, size, const [Color(0xFF221A33), Color(0xFF120D1D)]);
    final low = story ? h * 0.6 : h * 0.565;
    final window = Path()
      ..moveTo(30, low)
      ..lineTo(30, 150)
      ..cubicTo(30, 74, 128, 66, 180, 18)
      ..cubicTo(232, 66, 330, 74, 330, 150)
      ..lineTo(330, low)
      ..close();
    // Its light falls into the room.
    for (final (x, color) in [
      (60.0, Color(0x40D8283A)),
      (150.0, Color(0x40FFB23E)),
      (240.0, Color(0x4013A070)),
    ]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, low),
          Offset(x + 80, low),
          Offset(x + 80 + (x - 140) * 0.9, h),
          Offset(x - 20 + (x - 140) * 0.9, h),
        ], true),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
          ..shader = ui.Gradient.linear(Offset(0, low), Offset(0, h), [
            color,
            color.withValues(alpha: 0),
          ]),
      );
    }
    canvas
      ..drawPath(
        window,
        Paint()
          ..color = const Color(0x80FFB860)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
      )
      ..save()
      ..clipPath(window)
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF173B8C));
    const cell = 60.0;
    const jewels = [
      Color(0xFFD8283A),
      Color(0xFFFFA726),
      Color(0xFF14A06C),
      Color(0xFF8E3BC0),
    ];
    final lead = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF1A1020);
    for (var row = 0; row * cell < low + cell; row++) {
      for (var col = -1; col < 7; col++) {
        final c = Offset(col * cell + cell / 2 - 30 + 30, row * cell + 24);
        final i = (row * 3 + col * 5 + 20) % jewels.length;
        final outer = _star(c, 8, cell * 0.5, cell * 0.37, math.pi / 8);
        final inner = _star(c, 8, cell * 0.3, cell * 0.2);
        final kite = _star(
          c + const Offset(cell / 2, cell / 2),
          4,
          cell * 0.34,
          cell * 0.14,
        );
        canvas
          ..drawPath(outer, Paint()..color = jewels[i])
          ..drawPath(outer, lead)
          ..drawPath(inner, Paint()..color = jewels[(i + 1) % jewels.length])
          ..drawPath(inner, lead)
          ..drawCircle(c, cell * 0.09, Paint()..color = const Color(0xFFFFF0B8))
          ..drawCircle(c, cell * 0.09, lead)
          ..drawPath(kite, Paint()..color = const Color(0xFF1F86B5))
          ..drawPath(kite, lead);
      }
    }
    final sun = Offset(180, low * 0.5);
    canvas
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..blendMode = BlendMode.softLight
          ..shader = ui.Gradient.radial(
            sun,
            210,
            const [Color(0xFFFFF6D0), Color(0x80FFD070), Color(0x99000010)],
            const [0, 0.45, 1],
          ),
      )
      ..drawCircle(
        sun,
        150,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(sun, 150, const [
            Color(0x59FFD98A),
            Color(0x00FFD98A),
          ]),
      )
      ..restore();
    for (final (w, color) in [
      (13.0, Color(0xFF3B2A1A)),
      (9.0, Color(0xFFC79243)),
      (3.0, Color(0xFFFBE7AE)),
    ]) {
      canvas.drawPath(
        window,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = w
          ..color = color,
      );
    }
    return _Lettering(
      top: story ? 0.625 : 0.6,
      bottom: story ? 0.925 : 0.92,
      title: _gold,
      words: _cream,
      size: story ? 62 : 50,
      foot: 0.96,
    );
  }

  /// The minute before Maghrib, the street already dressed.
  _Lettering _sunset(Canvas canvas, Size size, bool story) {
    SkyPainter(
      moment: SkyMoment.byClock(DateTime.utc(2027, 2, 10, 17, 40)),
      moon: null,
      rtl: false,
      ground: const Color(0xFF1C1412),
    ).paint(canvas, Size(size.width, size.height * _lowHorizon));
    _goldMoon(canvas, Offset(292, story ? 190 : 150), story ? 24 : 19);
    _garland(canvas, story ? 66 : 44, 70, seed: 2);
    _garland(canvas, story ? 22 : 8, 58);
    final s = story ? 1.2 : 1.0;
    _hang(canvas, FanousShape.classic, 74, 78 * s, 74 * s, from: 40, glow: 0.8);
    _hang(canvas, FanousShape.melon, 180, 96 * s, 52 * s, from: 66, glow: 0.8);
    return _Lettering(
      top: story ? 0.4 : 0.425,
      bottom: story ? 0.76 : 0.77,
      title: const [Color(0xFFFFFDF3), Color(0xFFFFE6B0)],
      words: _cream,
      shadow: true,
      size: story ? 66 : 54,
      foot: 0.968,
    );
  }

  /// Fine gold lines on ivory, like an invitation.
  _Lettering _ivory(Canvas canvas, Size size, bool story) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(180, size.height * 0.4),
          size.height * 0.75,
          const [Color(0xFFFFFCF3), Color(0xFFF5EBD3)],
        ),
    );
    final box = Offset.zero & size;
    final foil = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = ui.Gradient.linear(
        box.topLeft,
        box.bottomRight,
        const [
          Color(0xFFB8872F),
          Color(0xFFE9C878),
          Color(0xFF9C6C1E),
          Color(0xFFDDB65F),
          Color(0xFFA87622),
        ],
        const [0, 0.3, 0.5, 0.75, 1],
      );
    // Half a great rosette in two corners.
    void rosette(Offset c, double r) {
      for (final (points, k) in [(16, 1.0), (16, 0.8), (16, 0.58), (8, 0.36)]) {
        canvas
          ..drawPath(_star(c, points, r * k, r * k * 0.84), foil)
          ..drawPath(
            _star(c, points, r * k, r * k * 0.84, math.pi / points),
            foil,
          );
      }
      for (var i = 0; i < 32; i++) {
        final a = i * math.pi / 16;
        final u = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + u * r * 0.38, c + u * r * 0.56, foil);
        canvas.drawCircle(c + u * r * 1.06, 1.6, foil);
      }
    }

    rosette(const Offset(360, 0), story ? 150 : 118);
    rosette(Offset(0, size.height), story ? 150 : 118);
    // A lantern of one line, a crescent in it.
    canvas
      ..save()
      ..translate(story ? 180 : 180, story ? 118 : 62)
      ..scale(story ? 1.02 : 0.78);
    final line = Path()
      ..moveTo(0, -300)
      ..lineTo(0, 12)
      ..addOval(Rect.fromCircle(center: const Offset(0, 17), radius: 5))
      ..moveTo(0, 22)
      ..cubicTo(4, 32, 20, 32, 20, 46)
      ..quadraticBezierTo(24, 56, 42, 60)
      ..lineTo(-42, 60)
      ..quadraticBezierTo(-24, 56, -20, 46)
      ..cubicTo(-20, 32, -4, 32, 0, 22)
      ..moveTo(-38, 60)
      ..lineTo(-30, 126)
      ..lineTo(30, 126)
      ..lineTo(38, 60)
      ..moveTo(-34, 126)
      ..lineTo(34, 126)
      ..quadraticBezierTo(24, 144, 7, 148)
      ..lineTo(-7, 148)
      ..quadraticBezierTo(-24, 144, -34, 126)
      ..moveTo(0, 148)
      ..lineTo(0, 166);
    canvas.drawPath(line, foil..strokeWidth = 1.5);
    foil.strokeWidth = 1;
    _goldMoon(canvas, const Offset(-1, 93), 19);
    canvas
      ..drawPath(
        _star(const Offset(9, 87), 5, 5.5, 2.3),
        Paint()..color = const Color(0xFFC9963A),
      )
      ..restore();
    return _Lettering(
      top: story ? 0.47 : 0.45,
      bottom: story ? 0.83 : 0.87,
      title: const [Color(0xFF0F5A45), Color(0xFF07352A)],
      words: const Color(0xFF6A5021),
      width: 280,
      size: story ? 62 : 54,
      foot: story ? 0.94 : 0.945,
    );
  }

  /// Lines of light turning around the words.
  _Lettering _light(Canvas canvas, Size size, bool story) {
    _fill(canvas, size, const [
      Color(0xFF05060C),
      Color(0xFF0B0D18),
      Color(0xFF05060C),
    ]);
    final c = Offset(180, size.height * (story ? 0.49 : 0.48));
    Fanous.paintGlow(
      canvas,
      c,
      260,
      strength: 0.42,
      color: const Color(0xFFE39A3A),
    );
    _stars(canvas, size, size.height, seed: 8);
    const n = 40;
    final r = story ? 164.0 : 160.0;
    final petals = Path();
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      Offset p(double k, double turn) =>
          c + Offset(math.cos(a + turn), math.sin(a + turn)) * r * k;
      petals
        ..moveTo(p(0.69, 0).dx, p(0.69, 0).dy)
        ..cubicTo(
          p(0.86, 0.34).dx,
          p(0.86, 0.34).dy,
          p(1.06, 0.3).dx,
          p(1.06, 0.3).dy,
          p(1.0, 0.62).dx,
          p(1.0, 0.62).dy,
        )
        ..moveTo(p(0.69, 0).dx, p(0.69, 0).dy)
        ..cubicTo(
          p(0.86, -0.34).dx,
          p(0.86, -0.34).dy,
          p(1.06, -0.3).dx,
          p(1.06, -0.3).dy,
          p(1.0, -0.62).dx,
          p(1.0, -0.62).dy,
        );
    }
    final shine = ui.Gradient.sweep(
      c,
      const [
        Color(0xFFFFF1C4),
        Color(0xFFE39A3A),
        Color(0xFF7A4616),
        Color(0xFFF7D184),
        Color(0xFFB8702A),
        Color(0xFFFFF1C4),
      ],
      const [0, 0.2, 0.42, 0.6, 0.82, 1],
    );
    for (final (width, blur) in [(3.0, 7.0), (1.6, 2.0), (0.7, 0.0)]) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = shine;
      if (blur > 0) line.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas
        ..drawPath(petals, line)
        ..drawCircle(c, r * 0.685, line)
        ..drawCircle(c, r * 1.01, line);
    }
    // One bright point, where the turning light is.
    final spark = c + Offset(math.cos(-0.95), math.sin(-0.95)) * r * 1.01;
    Fanous.paintGlow(canvas, spark, 42, strength: 1.6, color: _cream);
    canvas.drawPath(_star(spark, 4, 20, 1.4), Paint()..color = Colors.white);
    if (story) _goldMoon(canvas, const Offset(180, 92), 26);
    return _Lettering(
      top: story ? 0.36 : 0.31,
      bottom: story ? 0.62 : 0.65,
      title: _gold,
      words: _cream,
      width: 188,
      size: 46,
      foot: story ? 0.93 : 0.945,
    );
  }
}
