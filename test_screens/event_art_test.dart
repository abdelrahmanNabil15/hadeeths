// Draws the App Store in-app event images: a wide card (1920x1080) and a tall details page
// (1080x1920) for each event. They carry no words: the store writes the event's name over the foot.
//
//   flutter test test_screens/event_art_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';

const _card = Size(1920, 1080);
const _details = Size(1080, 1920);

void main() {
  for (final (name, size) in [('card', _card), ('details', _details)]) {
    testWidgets('Ramadan preparation, $name', (tester) async {
      await _shoot(tester, size, 'event_ramadan_$name', _Ramadan(size));
    });
    testWidgets('Ramadan khatma, $name', (tester) async {
      await _shoot(tester, size, 'event_khatma_$name', _Khatma(size));
    });
  }
}

Future<void> _shoot(
  WidgetTester tester,
  Size size,
  String name,
  Widget art,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: key, child: art),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/screens/art/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Lit lanterns over the city on a crescent night.
class _Ramadan extends StatelessWidget {
  const _Ramadan(this.size);

  final Size size;

  @override
  Widget build(BuildContext context) {
    final wide = size.width > size.height;
    return CustomPaint(
      size: size,
      painter: _Scene((canvas, size) {
        _night(
          canvas,
          size,
          moon: wide ? const Offset(1330, 250) : const Offset(770, 330),
          moonR: wide ? 92 : 104,
        );
        final lanterns = wide
            ? const [
                (FanousShape.star, Offset(170, 250), 2.0, 0.9),
                (FanousShape.classic, Offset(480, 90), 3.6, 1.0),
                (FanousShape.melon, Offset(870, 210), 2.6, 1.0),
                (FanousShape.star, Offset(1610, 170), 3.0, 1.0),
                (FanousShape.classic, Offset(1810, 60), 1.9, 0.9),
              ]
            : const [
                (FanousShape.star, Offset(900, 620), 2.7, 1.0),
                (FanousShape.classic, Offset(400, 330), 4.8, 1.0),
                (FanousShape.melon, Offset(135, 200), 2.0, 0.9),
                (FanousShape.melon, Offset(690, 800), 2.2, 0.9),
              ];
        for (final (shape, at, scale, light) in lanterns) {
          _lantern(canvas, shape, at, scale, light);
        }
      }),
    );
  }
}

/// The khatma's flower, part read, risen over the city like a moon.
class _Khatma extends StatelessWidget {
  const _Khatma(this.size);

  final Size size;

  @override
  Widget build(BuildContext context) {
    final wide = size.width > size.height;
    final centre = wide ? const Offset(960, 396) : const Offset(540, 760);
    final rose = wide ? 640.0 : 820.0;
    return Stack(
      children: [
        CustomPaint(
          size: size,
          painter: _Scene((canvas, size) {
            _night(
              canvas,
              size,
              moon: null,
              mosque: wide ? 0.62 : 0.9,
              behindCity: () => _halo(canvas, centre, rose * 1.05),
            );
            final lanterns = wide
                ? const [
                    (FanousShape.classic, Offset(370, 170), 2.9, 1.0),
                    (FanousShape.star, Offset(120, 40), 1.8, 0.9),
                    (FanousShape.melon, Offset(1550, 170), 2.9, 1.0),
                    (FanousShape.star, Offset(1800, 40), 1.8, 0.9),
                  ]
                : const [
                    (FanousShape.classic, Offset(170, 30), 2.2, 1.0),
                    (FanousShape.melon, Offset(910, 30), 2.2, 1.0),
                  ];
            for (final (shape, at, scale, light) in lanterns) {
              _lantern(canvas, shape, at, scale, light);
            }
            // A cream disc for the flower to lie on, edged in gold.
            final r = rose / 2;
            canvas
              ..drawCircle(
                centre,
                r + 22,
                Paint()
                  ..shader = ui.Gradient.linear(
                    centre - Offset(r, r),
                    centre + Offset(r, r),
                    const [
                      Color(0xFFFFF3C8),
                      Color(0xFFD59B3A),
                      Color(0xFFF7DE98),
                    ],
                    const [0, 0.55, 1],
                  ),
              )
              ..drawCircle(
                centre,
                r + 12,
                Paint()..color = const Color(0xFFFFF8E8),
              );
          }),
        ),
        Positioned(
          left: centre.dx - rose / 2,
          top: centre.dy - rose / 2,
          child: KhatmaRose(
            size: rose,
            juz: [for (var i = 0; i < 17; i++) 1, 0.5],
            child: ClothEmblem(ClothFigure.mushaf, size: rose * 0.42),
          ),
        ),
      ],
    );
  }
}

class _Scene extends CustomPainter {
  const _Scene(this.draw);

  final void Function(Canvas canvas, Size size) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(_Scene old) => false;
}

void _night(
  Canvas canvas,
  Size size, {
  required Offset? moon,
  double moonR = 90,
  double mosque = 1,
  void Function()? behindCity,
}) {
  final w = size.width, h = size.height;
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, h),
        const [
          Color(0xFF070B1E),
          Color(0xFF111A45),
          Color(0xFF2B2560),
          Color(0xFF6B3F78),
          Color(0xFFC4776B),
        ],
        const [0, 0.32, 0.56, 0.76, 0.92],
      ),
  );
  final random = math.Random(11);
  for (var i = 0; i < 260; i++) {
    final y = math.pow(random.nextDouble(), 1.5) * h * 0.66;
    final near = random.nextDouble();
    canvas.drawCircle(
      Offset(random.nextDouble() * w, y),
      0.8 + 2.0 * near * near * near,
      Paint()
        ..color = Color.fromRGBO(
          255,
          248,
          226,
          (0.25 + 0.7 * random.nextDouble()) * (1 - y / (h * 0.75)),
        ),
    );
  }
  if (moon != null) {
    _halo(canvas, moon, moonR * 4.2, strength: 0.5);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: moonR)),
        Path()..addOval(
          Rect.fromCircle(
            center: moon + Offset(-moonR * 0.42, -moonR * 0.2),
            radius: moonR * 0.86,
          ),
        ),
      ),
      Paint()
        ..shader = ui.Gradient.linear(
          moon - Offset(0, moonR),
          moon + Offset(0, moonR),
          const [Color(0xFFFFF6DC), Color(0xFFF1D79A)],
        ),
    );
  }
  behindCity?.call();
  final unit = math.min(w, h) / 1080;
  _city(canvas, size, h * 0.86, unit * 0.62, 5, const Color(0xFF3B2B5C));
  _city(canvas, size, h * 0.955, unit * 0.8, 9, const Color(0xFF15153A));
  _mosque(canvas, Offset(w * 0.5, h), unit * mosque, const Color(0xFF15153A));
}

void _halo(Canvas canvas, Offset c, double r, {double strength = 0.8}) =>
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r,
          [
            Color.fromRGBO(255, 214, 140, 0.5 * strength),
            Color.fromRGBO(255, 200, 130, 0.16 * strength),
            const Color(0x00FFC882),
          ],
          const [0, 0.5, 1],
        ),
    );

/// Hung from the top edge on a fine chain; [at] is the top of the lantern.
void _lantern(
  Canvas canvas,
  FanousShape shape,
  Offset at,
  double scale,
  double light,
) {
  canvas
    ..drawLine(
      Offset(at.dx, 0),
      at + Offset(0, 6 * scale),
      Paint()
        ..color = const Color(0xFFC99A4B)
        ..strokeWidth = 1.1 * scale,
    )
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(scale);
  Fanous.paintGlow(canvas, Fanous.flame, 125, strength: light);
  Fanous.paint(canvas, shape, light: light);
  canvas.restore();
}

/// A row of roofs, domes and thin minarets, from [top] down.
void _city(
  Canvas canvas,
  Size size,
  double top,
  double unit,
  int seed,
  Color color,
) {
  final random = math.Random(seed);
  final paint = Paint()..color = color;
  canvas.drawRect(
    Rect.fromLTRB(0, top + 40 * unit, size.width, size.height),
    paint,
  );
  var x = -40.0 * unit;
  while (x < size.width) {
    final width = (70 + random.nextDouble() * 110) * unit;
    final roof = top - random.nextDouble() * 60 * unit;
    canvas.drawRect(Rect.fromLTRB(x, roof, x + width + 1, size.height), paint);
    final kind = random.nextInt(5);
    final c = Offset(x + width / 2, roof);
    if (kind == 0) {
      canvas.drawPath(_dome(c, width * 0.36), paint);
    } else if (kind == 1) {
      _minaret(canvas, c, 190 * unit, 11 * unit, paint);
    }
    x += width;
  }
}

void _mosque(Canvas canvas, Offset foot, double unit, Color color) {
  final paint = Paint()..color = color;
  final base = foot.translate(0, -170 * unit);
  canvas
    ..drawRect(
      Rect.fromLTRB(
        base.dx - 330 * unit,
        base.dy,
        base.dx + 330 * unit,
        foot.dy,
      ),
      paint,
    )
    ..drawPath(_dome(base, 165 * unit), paint)
    ..drawPath(_dome(base.translate(-235 * unit, 0), 62 * unit), paint)
    ..drawPath(_dome(base.translate(235 * unit, 0), 62 * unit), paint);
  for (final side in [-1, 1]) {
    _minaret(
      canvas,
      base.translate(side * 345 * unit, 20 * unit),
      330 * unit,
      19 * unit,
      paint,
    );
  }
  final light = Paint()..color = const Color(0xFFF6C878);
  for (final x in [-260, -190, -75, 0, 75, 190, 260]) {
    final c = base.translate(x * unit, 0);
    final r = (x == 0 ? 17 : 12) * unit;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r, c.dy + 105 * unit)
        ..lineTo(c.dx - r, c.dy + 55 * unit)
        ..quadraticBezierTo(c.dx - r, c.dy + 38 * unit, c.dx, c.dy + 26 * unit)
        ..quadraticBezierTo(
          c.dx + r,
          c.dy + 38 * unit,
          c.dx + r,
          c.dy + 55 * unit,
        )
        ..lineTo(c.dx + r, c.dy + 105 * unit)
        ..close(),
      light,
    );
  }
}

/// A pointed dome standing on [c], with its finial.
Path _dome(Offset c, double r) => Path()
  ..moveTo(c.dx - r, c.dy + 1)
  ..cubicTo(
    c.dx - r * 1.08,
    c.dy - r * 0.72,
    c.dx - r * 0.42,
    c.dy - r * 0.98,
    c.dx,
    c.dy - r * 1.22,
  )
  ..cubicTo(
    c.dx + r * 0.42,
    c.dy - r * 0.98,
    c.dx + r * 1.08,
    c.dy - r * 0.72,
    c.dx + r,
    c.dy + 1,
  )
  ..close()
  ..addRect(
    Rect.fromLTRB(
      c.dx - r * 0.018,
      c.dy - r * 1.5,
      c.dx + r * 0.018,
      c.dy - r * 1.15,
    ),
  );

void _minaret(Canvas canvas, Offset foot, double h, double half, Paint paint) {
  Rect box(double from, double to, double w) => Rect.fromLTRB(
    foot.dx - w,
    foot.dy - h * to,
    foot.dx + w,
    foot.dy - h * from,
  );
  canvas
    ..drawRect(box(-0.45, 0.55, half), paint)
    ..drawRect(box(0.55, 0.585, half * 1.6), paint)
    ..drawRect(box(0.585, 0.8, half * 0.72), paint)
    ..drawRect(box(0.8, 0.825, half * 1.2), paint)
    ..drawPath(
      Path()
        ..moveTo(foot.dx - half * 0.72, foot.dy - h * 0.825)
        ..lineTo(foot.dx, foot.dy - h)
        ..lineTo(foot.dx + half * 0.72, foot.dy - h * 0.825)
        ..close(),
      paint,
    );
}
