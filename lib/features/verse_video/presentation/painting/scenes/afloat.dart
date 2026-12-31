import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';

/// What the air of a photograph carries.
enum Afloat { nothing, motes, petals, leaves, snow }

/// A petal one unit tall each way from its middle.
final petalShape = Path()
  ..moveTo(0, -1)
  ..cubicTo(0.9, -0.8, 0.85, 0.5, 0, 1)
  ..cubicTo(-0.85, 0.5, -0.9, -0.8, 0, -1)
  ..close();

final _specks = Specks(83, 52);

/// Draws what is [afloat] at [t], the voice stirring it.
void paintAfloat(Canvas canvas, Afloat afloat, double t, double voice) {
  switch (afloat) {
    case Afloat.nothing:
      return;
    case Afloat.motes:
      _motes(canvas, t, voice);
    case Afloat.snow:
      _snow(canvas, t);
    case Afloat.petals:
      paintPetals(canvas, _specks.all.take(34), t, const [
        Color(0xFFFFE3EA),
        Color(0xFFF3A9BE),
      ]);
    case Afloat.leaves:
      paintPetals(canvas, _specks.all.take(20), t, const [
        Color(0xFFE9A13B),
        Color(0xFFB4481E),
      ], size: 1.35);
  }
}

/// Petals, or leaves, turning over as they fall across the picture.
void paintPetals(
  Canvas canvas,
  Iterable<Speck> specks,
  double t,
  List<Color> colors, {
  double size = 1,
}) {
  final paint = Paint();
  for (final s in specks) {
    final fall = (s.y * 700 + t * (12 + s.size * 22)) % 700;
    final x =
        (s.x * 420 + fall * 0.22 + math.sin(t * 0.9 + s.phase) * 18) % 420 - 30;
    final r = (3 + s.size * 4.5) * size;
    canvas
      ..save()
      ..translate(x, fall - 30)
      ..rotate(s.phase + t * (0.5 + s.size))
      // Seen edge on as it turns over.
      ..scale(r * (0.35 + 0.65 * math.cos(t * 1.1 + s.phase).abs()), r)
      ..drawPath(
        petalShape,
        paint..color = blend(colors.first, colors.last, s.size),
      )
      ..restore();
  }
}

void _motes(Canvas canvas, double t, double voice) {
  final paint = Paint();
  for (final s in _specks.all) {
    final glow = 0.5 + 0.5 * math.sin(t * (0.5 + s.size * 0.6) + s.phase);
    canvas.drawCircle(
      Offset(
        (s.x * 360 + t * (2 + 4 * s.size) + math.sin(t * 0.3 + s.phase) * 10) %
            360,
        (s.y * 640 - t * (3 + 5 * s.size)) % 640,
      ),
      0.5 + s.size * s.size * 1.5,
      paint
        ..color = Color.fromRGBO(
          255,
          232,
          190,
          glow * (0.28 + 0.3 * voice + 0.15 * s.size),
        ),
    );
  }
}

void _snow(Canvas canvas, double t) {
  final paint = Paint();
  for (var layer = 0; layer < 2; layer++) {
    for (final s in _specks.all) {
      final near = (s.size + layer) / 2;
      canvas.drawCircle(
        Offset(
          (s.x * 380 + layer * 97 + math.sin(t * 0.6 + s.phase) * 12) % 380 -
              10,
          (s.y * 660 + layer * 211 + t * (16 + near * 34)) % 660 - 10,
        ),
        0.7 + near * near * 2.5,
        paint..color = Color.fromRGBO(255, 255, 255, 0.35 + 0.45 * near),
      );
    }
  }
}
