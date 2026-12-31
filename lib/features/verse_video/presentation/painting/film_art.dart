import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// The field every film is drawn on, in logical pixels; saved at up to three times this.
const filmSize = Size(360, 640);

double clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
double mix(double a, double b, double p) => a + (b - a) * p;
Color blend(Color a, Color b, double p) => Color.lerp(a, b, clamp01(p))!;

/// 0 to 1, gently at both ends.
double ease(double p) {
  final x = clamp01(p);
  return x * x * (3 - 2 * x);
}

/// 0 to 1, quick and then gentle.
double easeOut(double p) => 1 - math.pow(1 - clamp01(p), 3).toDouble();

const tau = math.pi * 2;

Paint vertical(double top, double bottom, List<Color> colors) => Paint()
  ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, bottom), colors, [
    for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
  ]);

Paint radial(Offset at, double radius, List<Color> colors) => Paint()
  ..shader = ui.Gradient.radial(at, radius, colors, [
    for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
  ]);

const filmRect = Rect.fromLTWH(0, 0, 360, 640);

/// The eight-pointed star of two squares.
Path khatam(Offset c, double r, [double turn = 0]) => Path()
  ..addPolygon([
    for (var i = 0; i < 16; i++)
      c +
          Offset(math.cos(turn + i * tau / 16), math.sin(turn + i * tau / 16)) *
              (i.isEven ? r : r * 0.765),
  ], true);

/// Draws [paint] once into an image [width] by [height] logical pixels, [scale] times as fine.
ui.Image still(
  double width,
  double height,
  double scale,
  void Function(Canvas canvas) paint,
) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder)..scale(scale));
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    math.max(1, (width * scale).ceil()),
    math.max(1, (height * scale).ceil()),
  );
  picture.dispose();
  return image;
}

/// A cloth of [columns] by [rows] knots, each with a place and a colour, the colours running into
/// each other between them. One drawing, however fine it is.
ui.Vertices mesh(
  int columns,
  int rows,
  (Offset, Color) Function(int column, int row) knot,
) {
  final places = Float32List(columns * rows * 2);
  final colors = Int32List(columns * rows);
  for (var row = 0, i = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++, i++) {
      final (at, color) = knot(column, row);
      places[i * 2] = at.dx;
      places[i * 2 + 1] = at.dy;
      colors[i] = color.toARGB32();
    }
  }
  final corners = Uint16List((columns - 1) * (rows - 1) * 6);
  var k = 0;
  for (var row = 0; row < rows - 1; row++) {
    for (var column = 0; column < columns - 1; column++) {
      final a = row * columns + column;
      for (final corner in [
        a,
        a + 1,
        a + columns,
        a + 1,
        a + columns + 1,
        a + columns,
      ]) {
        corners[k++] = corner;
      }
    }
  }
  return ui.Vertices.raw(
    ui.VertexMode.triangles,
    places,
    colors: colors,
    indices: corners,
  );
}

/// One of [Specks]: its place from 0 to 1 each way, its size and its moment.
typedef Speck = ({double x, double y, double size, double phase});

/// Points with a place, a size and a moment of their own, always the same for one [seed].
class Specks {
  Specks(int seed, int count) {
    final random = math.Random(seed);
    for (var i = 0; i < count; i++) {
      _all.add((
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: random.nextDouble(),
        phase: random.nextDouble() * tau,
      ));
    }
  }

  final _all = <Speck>[];

  Iterable<Speck> get all => _all;
}
