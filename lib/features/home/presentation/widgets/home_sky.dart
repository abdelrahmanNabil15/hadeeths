import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';

/// The colours of the sky at each [SkyStage], from the top of the sky to the horizon. Each keeps
/// white text above 4.5:1 over the part of the sky that carries text, under [HomeSky]'s shade (a
/// unit test checks every one).
abstract final class SkyPalette {
  static const stops = [0.0, 0.4, 0.7, 1.0];

  static const Map<SkyStage, List<Color>> colors = {
    SkyStage.night: _night,
    SkyStage.dawn: [
      Color(0xFF0F1A42),
      Color(0xFF2A3568),
      Color(0xFF8A6A86),
      Color(0xFFD08C78),
    ],
    SkyStage.sunrise: [
      Color(0xFF28497A),
      Color(0xFF5A6F98),
      Color(0xFFD3A99C),
      Color(0xFFF6C590),
    ],
    SkyStage.morning: [
      Color(0xFF1E5486),
      Color(0xFF3F72A2),
      Color(0xFFA9C4D6),
      Color(0xFFF0DEC2),
    ],
    SkyStage.day: [
      Color(0xFF175088),
      Color(0xFF2F6BA1),
      Color(0xFF8FB8D8),
      Color(0xFFD6E5EE),
    ],
    SkyStage.noon: [
      Color(0xFF144C85),
      Color(0xFF2C679E),
      Color(0xFF86B2D8),
      Color(0xFFD1E3EE),
    ],
    SkyStage.afternoon: [
      Color(0xFF20527F),
      Color(0xFF466F98),
      Color(0xFFA7B8C2),
      Color(0xFFEDD1A2),
    ],
    SkyStage.golden: [
      Color(0xFF25446F),
      Color(0xFF56688F),
      Color(0xFFC79A86),
      Color(0xFFF4B678),
    ],
    SkyStage.sunset: [
      Color(0xFF232B58),
      Color(0xFF58487A),
      Color(0xFFB35F74),
      Color(0xFFF1955A),
    ],
    SkyStage.dusk: [
      Color(0xFF0E1534),
      Color(0xFF22284F),
      Color(0xFF4B3D63),
      Color(0xFF8E5A5C),
    ],
    SkyStage.nightAgain: _night,
  };

  static const _night = [
    Color(0xFF050A1A),
    Color(0xFF0A1430),
    Color(0xFF1C2A4E),
    Color(0xFF3A3A55),
  ];

  /// The sky's four colours at [moment], blended between the stages around it.
  static List<Color> at(SkyMoment moment) {
    final (from, to, t) = moment.blend;
    final a = colors[from]!, b = colors[to]!;
    return [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!];
  }

  /// The shade laid over the sky behind the text: black, this strong down to [shadeFull] of the
  /// sky's height, then fading out by [shadeEnd].
  static const shadeAlpha = 0.28;
  static const shadeFull = 0.5;
  static const shadeEnd = 0.8;
}

/// The sky over the home screen at [moment]: its colours, the sun on its arc, clouds lit by it,
/// the stars and the moon at night, and a city with a mosque on the horizon. The day runs in
/// reading order: the sun rises on the reading side's start and sets at its end.
///
/// It is a picture only: screen readers skip it.
class HomeSky extends StatelessWidget {
  const HomeSky({
    super.key,
    required this.moment,
    this.moon,
    this.ground = const Color(0x00000000),
  });

  final SkyMoment moment;

  /// The colour the foot of the city fades into: the page under the sky.
  final Color ground;

  /// The moon's shape tonight; none is drawn without it.
  final MoonPhase? moon;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: RepaintBoundary(
        // Its clouds are wide blurs, too costly to draw for every frame.
        child: StillPaint(
          painter: SkyPainter(
            moment: moment,
            moon: moon,
            rtl: rtl,
            ground: ground,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Paints [HomeSky]; also the sky of some greeting cards.
class SkyPainter extends CustomPainter {
  SkyPainter({
    required this.moment,
    required this.moon,
    required this.rtl,
    required this.ground,
  });

  final SkyMoment moment;
  final MoonPhase? moon;
  final bool rtl;
  final Color ground;

  /// Where the ground starts, as a share of the height.
  static const _ground = 0.84;

  @override
  void paint(Canvas canvas, Size size) {
    // Some shapes reach below the foot; nothing is drawn outside the sky itself.
    canvas.clipRect(Offset.zero & size);
    final w = size.width, h = size.height;
    final colors = SkyPalette.at(moment);
    final horizon = h * _ground;
    final sky = Rect.fromLTWH(0, 0, w, horizon + 1);

    canvas.drawRect(
      sky,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, horizon),
          colors,
          SkyPalette.stops,
        ),
    );

    // Where the day starts and ends across the screen.
    double across(double f) =>
        rtl ? w * (0.94 - 0.88 * f) : w * (0.06 + 0.88 * f);
    final east = across(0);

    _dawnGlow(canvas, size, east, horizon);
    _stars(canvas, size, horizon);
    _moon(canvas, size);
    _sun(canvas, size, across, horizon);
    _clouds(canvas, size, colors);
    _city(canvas, size, colors, horizon);
    _shade(canvas, size);
  }

  void _dawnGlow(Canvas canvas, Size size, double east, double horizon) {
    // Strongest at Fajr's end, before the sun is up; gone by morning.
    final s = moment.stage;
    final strength = s < 0.5 || s > 2.8
        ? 0.0
        : (s < 1.6 ? (s - 0.5) / 1.1 : 1 - (s - 1.6) / 1.2);
    if (strength <= 0) return;
    final r = size.width * 0.75;
    canvas.drawCircle(
      Offset(east, horizon),
      r,
      Paint()
        ..shader = ui.Gradient.radial(Offset(east, horizon), r, [
          const Color(0xFFF4A77A).withValues(alpha: 0.55 * strength),
          const Color(0x00F4A77A),
        ]),
    );
  }

  void _stars(Canvas canvas, Size size, double horizon) {
    if (moment.night <= 0.02) return;
    final r = math.Random(7);
    final paint = Paint();
    final count = (size.width * size.height / 900).round();
    for (var i = 0; i < count; i++) {
      final x = r.nextDouble() * size.width;
      final y = r.nextDouble() * horizon * 0.8;
      final b = r.nextDouble();
      paint.color =
          (b > 0.9 ? const Color(0xFFFFF4DC) : const Color(0xFFDCE4FF))
              .withValues(alpha: (0.25 + r.nextDouble() * 0.7) * moment.night);
      canvas.drawCircle(
        Offset(x, y),
        b > 0.97 ? 1.3 : (b > 0.8 ? 0.85 : 0.5),
        paint,
      );
    }
  }

  void _moon(Canvas canvas, Size size) {
    final phase = moon;
    if (phase == null || moment.night < 0.25 || phase.lit < 0.04) return;
    final alpha = ((moment.night - 0.25) / 0.5).clamp(0.0, 1.0);
    // Low on the side away from the text.
    final c = Offset(size.width * (rtl ? 0.2 : 0.8), size.height * 0.5);
    const r = 15.0;
    canvas.drawCircle(
      c,
      r * 4,
      Paint()
        ..shader = ui.Gradient.radial(c, r * 4, [
          const Color(0xFFF6EED2).withValues(alpha: 0.28 * alpha),
          const Color(0x00F6EED2),
        ]),
    );
    // The dark part, faintly lit by the earth; left out around the new moon, where it would read
    // as an eclipse rather than a crescent.
    if (phase.lit >= 0.15) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = const Color(0xFF2B3550).withValues(alpha: 0.35 * alpha),
      );
    }
    // The lit part: the half disc on the lit side, less (a crescent) or plus (more than half) an
    // ellipse as wide as the shadow's edge is curved.
    final sunset = rtl ? -1.0 : 1.0; // the side the day ends on
    final litSide = phase.waxing
        ? sunset
        : -sunset; // waxing: lit toward the set sun
    final half = Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        litSide * math.pi,
        false,
      )
      ..close();
    final edge = Path()
      ..addOval(
        Rect.fromCenter(
          center: c,
          width: 2 * r * (1 - 2 * phase.lit).abs(),
          height: 2 * r,
        ),
      );
    final lit = Path.combine(
      phase.lit < 0.5 ? PathOperation.difference : PathOperation.union,
      half,
      edge,
    );
    canvas.drawPath(
      lit,
      Paint()..color = const Color(0xFFF8F0D6).withValues(alpha: alpha),
    );
  }

  void _sun(
    Canvas canvas,
    Size size,
    double Function(double) across,
    double horizon,
  ) {
    final sun = moment.sun;
    if (sun == null) return;
    final top = size.height * 0.1;
    final c = Offset(
      across(sun.across),
      horizon - (horizon - top) * sun.height,
    );
    final low =
        1.0 - math.min(1.0, sun.height * 1.6); // 1 on the horizon, 0 high up
    final core = Color.lerp(
      const Color(0xFFFFFDF6),
      const Color(0xFFFFB25C),
      low,
    )!;
    final halo = Color.lerp(
      const Color(0xFFFFF3D6),
      const Color(0xFFFF9A4A),
      low,
    )!;
    final r = size.width * (0.42 + 0.2 * low);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r,
          [
            core,
            halo.withValues(alpha: 0.9),
            halo.withValues(alpha: 0.4 + 0.2 * low),
            halo.withValues(alpha: 0.1 + 0.1 * low),
            halo.withValues(alpha: 0),
          ],
          const [0, 0.07, 0.25, 0.6, 1],
        ),
    );
    canvas.drawCircle(c, 12 + 4 * low, Paint()..color = core);
  }

  void _clouds(Canvas canvas, Size size, List<Color> sky) {
    final r = math.Random(11);
    final sun = moment.sun;
    final low = sun == null ? 1.0 : 1.0 - math.min(1.0, sun.height * 1.6);
    // White by day, warm when the sun is low, a dim blue-grey at night.
    final day = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFFFFC9A6),
      low,
    )!;
    final tint = Color.lerp(day, const Color(0xFF8C93B8), moment.night)!;
    final strength = 1 - 0.6 * moment.night;
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    for (var i = 0; i < 16; i++) {
      final cx = r.nextDouble() * size.width * 1.2 - size.width * 0.1;
      final cy = size.height * (0.06 + r.nextDouble() * 0.5);
      final cw = size.width * (0.3 + r.nextDouble() * 0.45);
      final ch = 8 + r.nextDouble() * 16;
      paint.color = tint.withValues(
        alpha: (0.08 + r.nextDouble() * 0.16) * strength,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: cw, height: ch),
        paint,
      );
    }
  }

  void _city(Canvas canvas, Size size, List<Color> sky, double horizon) {
    final w = size.width;
    final horizonColor = sky.last;
    final far = Color.lerp(horizonColor, const Color(0xFF3A3432), 0.42)!;
    final mid = Color.lerp(horizonColor, const Color(0xFF2A2522), 0.64)!;
    final front = Color.lerp(sky[2], const Color(0xFF15110F), 0.86)!;
    _skyline(canvas, w, horizon - 14, far, seed: 9, low: 8, high: 26);
    // Haze settles over the far city.
    canvas.drawRect(
      Rect.fromLTWH(0, horizon - 70, w, 90),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, horizon - 70),
          Offset(0, horizon + 20),
          [
            horizonColor.withValues(alpha: 0),
            horizonColor.withValues(alpha: 0.8),
          ],
        ),
    );
    _skyline(canvas, w, horizon + 4, mid, seed: 21, low: 6, high: 20);
    if (moment.night > 0.05) _windows(canvas, w, horizon);
    final scale = (w / 390).clamp(0.8, 1.6) * 0.9;
    _mosque(canvas, Offset(w * 0.62, horizon + 18), scale, front);
    // The foot of the city fades into the page, so the sky meets it without a band.
    final foot = Rect.fromLTWH(0, horizon + 4, w, size.height - horizon);
    final fade = ground.a == 0 ? front : ground;
    canvas.drawRect(
      foot,
      Paint()
        ..shader = ui.Gradient.linear(foot.topLeft, foot.bottomLeft, [
          front,
          fade,
        ]),
    );
  }

  void _windows(Canvas canvas, double w, double horizon) {
    final r = math.Random(17);
    final paint = Paint();
    for (var i = 0; i < (w / 9).round(); i++) {
      paint.color = const Color(
        0xFFFFCB73,
      ).withValues(alpha: (0.45 + r.nextDouble() * 0.5) * moment.night);
      canvas.drawRect(
        Rect.fromLTWH(
          r.nextDouble() * w,
          horizon - 18 + r.nextDouble() * 20,
          1.6,
          2.2,
        ),
        paint,
      );
    }
  }

  /// Rooftops, with now and then a minaret or a dome.
  void _skyline(
    Canvas canvas,
    double w,
    double base,
    Color color, {
    required int seed,
    required double low,
    required double high,
  }) {
    final r = math.Random(seed);
    final path = Path()..moveTo(-10, base + 60);
    var x = -10.0;
    while (x < w + 10) {
      final bw = 8 + r.nextDouble() * 22;
      final bh = low + r.nextDouble() * (high - low);
      path
        ..lineTo(x, base - bh)
        ..lineTo(x + bw, base - bh);
      x += bw;
      if (r.nextDouble() < 0.18) {
        final tall = 20 + r.nextDouble() * 18;
        path
          ..lineTo(x + 2, base - bh)
          ..lineTo(x + 2, base - bh - tall)
          ..lineTo(x + 5, base - bh - tall - 8)
          ..lineTo(x + 8, base - bh - tall)
          ..lineTo(x + 8, base - bh);
        x += 10;
      }
      if (r.nextDouble() < 0.14) {
        final dr = 7 + r.nextDouble() * 6;
        path.arcToPoint(
          Offset(x + 2 * dr, base - bh),
          radius: Radius.circular(dr),
        );
        x += 2 * dr;
      }
    }
    path
      ..lineTo(w + 10, base + 60)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// An Ottoman-style mosque: a prayer hall, corner domes and half-domes stepping up to the main
  /// dome on its drum, and two pencil minarets with balconies, each topped by a crescent.
  void _mosque(Canvas canvas, Offset base, double s, Color color) {
    final paint = Paint()..color = color;
    Rect box(double x, double y, double w, double h) =>
        Rect.fromLTWH(base.dx + x * s, base.dy - (y + h) * s, w * s, h * s);
    void dome(double x, double y, double rx, double ry) => canvas.drawArc(
      Rect.fromCenter(
        center: Offset(base.dx + x * s, base.dy - y * s),
        width: 2 * rx * s,
        height: 2 * ry * s,
      ),
      math.pi,
      math.pi,
      true,
      paint,
    );
    void finial(double x, double y, double h) {
      canvas.drawRect(box(x - 0.5, y, 1, h), paint);
      final c = Offset(base.dx + x * s, base.dy - (y + h + 2.2) * s);
      final cr = 2.2 * s;
      final crescent = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: cr)),
        Path()..addOval(
          Rect.fromCircle(
            center: c.translate(cr * 0.55, -cr * 0.2),
            radius: cr * 0.85,
          ),
        ),
      );
      canvas.drawPath(crescent, paint);
    }

    canvas.drawRect(box(-62, 0, 124, 26), paint);
    dome(-44, 26, 16, 12);
    dome(44, 26, 16, 12);
    dome(-26, 30, 16, 15);
    dome(26, 30, 16, 15);
    canvas.drawRect(box(-18, 26, 36, 14), paint);
    dome(0, 40, 22, 22);
    finial(0, 62, 6);
    for (final x in [-74.0, 74.0]) {
      canvas
        ..drawRect(box(x - 3.2, 0, 6.4, 96), paint)
        ..drawRect(box(x - 4.6, 60, 9.2, 2.4), paint)
        ..drawRect(box(x - 4.6, 84, 9.2, 2.4), paint)
        ..drawPath(
          Path()
            ..moveTo(base.dx + (x - 3.2) * s, base.dy - 96 * s)
            ..lineTo(base.dx + x * s, base.dy - 116 * s)
            ..lineTo(base.dx + (x + 3.2) * s, base.dy - 96 * s)
            ..close(),
          paint,
        );
      finial(x, 116, 3);
    }
  }

  void _shade(Canvas canvas, Size size) {
    final h = size.height;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, h * SkyPalette.shadeEnd),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h * SkyPalette.shadeEnd),
          [
            Colors.black.withValues(alpha: SkyPalette.shadeAlpha),
            Colors.black.withValues(alpha: SkyPalette.shadeAlpha),
            Colors.black.withValues(alpha: 0),
          ],
          [0, SkyPalette.shadeFull / SkyPalette.shadeEnd, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.moment.stage != moment.stage ||
      old.moment.night != moment.night ||
      old.moment.sun?.across != moment.sun?.across ||
      old.moon?.lit != moon?.lit ||
      old.rtl != rtl ||
      old.ground != ground;
}
