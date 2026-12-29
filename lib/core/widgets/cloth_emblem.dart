import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// What a [ClothEmblem] shows.
enum ClothFigure { bag, dates, lantern, mushaf, mat, beads }

/// A picture cut and sewn from the same cloth as the tent.
class ClothEmblem extends StatelessWidget {
  const ClothEmblem(this.figure, {super.key, required this.size});

  final ClothFigure figure;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: ClothEmblemPainter(figure, ClothColors.of(context)),
      ),
    ),
  );
}

/// Drawn on a 100 by 100 field.
class ClothEmblemPainter extends CustomPainter {
  const ClothEmblemPainter(this.figure, this.cloth);

  final ClothFigure figure;
  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    switch (figure) {
      case ClothFigure.bag:
        _bag(canvas);
      case ClothFigure.dates:
        _dates(canvas);
      case ClothFigure.lantern:
        lantern(canvas);
      case ClothFigure.mushaf:
        _mushaf(canvas);
      case ClothFigure.mat:
        _mat(canvas);
      case ClothFigure.beads:
        _beads(canvas);
    }
  }

  /// A cotton tote: long soft handles, a wide hem and a woven foot.
  void _bag(Canvas canvas) {
    _packed(canvas);
    for (final (color, inset) in [(cloth.ink, 4.0), (cloth.ochre, 0.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(32 + inset, 46)
          ..cubicTo(30 + inset, 20, 36 + inset, 5 + inset, 50, 5 + inset)
          ..cubicTo(64 - inset, 5 + inset, 70 - inset, 20, 68 - inset, 46),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.4,
      );
    }
    // The cloth sags a little between its corners.
    final body = Path()
      ..moveTo(15, 35)
      ..quadraticBezierTo(50, 39, 85, 35)
      ..cubicTo(84, 58, 87, 76, 88, 93)
      ..quadraticBezierTo(50, 99, 12, 93)
      ..cubicTo(13, 76, 16, 58, 15, 35)
      ..close();
    canvas.patch(body, cloth.madder, edge: cloth.ink, edgeWidth: 1);
    canvas
      ..save()
      ..clipPath(body);
    // Hem and foot follow the sag.
    Path sag(double y, double dip) => Path()
      ..moveTo(0, y)
      ..quadraticBezierTo(50, y + dip, 100, y);
    void strip(double y, double dip, double width, Color color) =>
        canvas.drawPath(
          sag(y, dip),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = width,
        );
    strip(39, 5, 9, cloth.ochre);
    canvas.stitches(sag(39, 5), cloth.ink);
    strip(86, 7, 10, cloth.indigo);
    for (var i = 0; i < 12; i++) {
      final x = 6 + i * 8.0, t = x / 100;
      canvas.drawPath(
        ClothCut.diamond(Offset(x, 86 + 7 * 2 * t * (1 - t)), 0, 4, 2.4),
        Paint()..color = cloth.cream,
      );
    }
    canvas.restore();
    // The handles are sewn on over the hem.
    for (final x in [32.0, 68.0]) {
      canvas.patch(
        Path()..addRect(
          Rect.fromCenter(center: Offset(x, 45), width: 6, height: 9),
        ),
        cloth.ochre,
        edge: cloth.ink,
        edgeWidth: 0.8,
      );
    }
    _flower(canvas, const Offset(50, 65), 18, 8, cloth.cream, cloth.leaf);
    canvas
      ..patch(ClothCut.star(const Offset(50, 65), 8, 7, 4.6), cloth.ochre)
      ..drawCircle(const Offset(50, 65), 2, Paint()..color = cloth.madder);
  }

  /// What shows above the bag's hem: a lantern, a mushaf in its cover and a rolled prayer mat.
  void _packed(Canvas canvas) {
    canvas
      ..save()
      ..translate(9, -4)
      ..scale(0.46);
    lantern(canvas);
    canvas
      ..restore()
      ..save()
      ..translate(51, 20)
      ..rotate(-0.1);
    final cover = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -15, 22, 36),
      const Radius.circular(1.6),
    );
    canvas
      ..patch(Path()..addRRect(cover.shift(const Offset(1.8, 0))), cloth.cream)
      ..patch(Path()..addRRect(cover), cloth.leaf, edge: cloth.ochre)
      ..patch(ClothCut.star(const Offset(0, -2), 8, 6, 4), cloth.ochre)
      ..restore()
      ..save()
      ..translate(76, 23)
      ..rotate(0.2);
    final mat = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6.5, -20, 13, 40),
          const Radius.circular(3),
        ),
      );
    canvas
      ..patch(mat, cloth.indigo, edge: cloth.cream, edgeWidth: 1.2)
      ..drawRect(
        const Rect.fromLTWH(-6, -13, 12, 3),
        Paint()..color = cloth.ochre,
      )
      ..drawRect(
        const Rect.fromLTWH(-6, -8, 12, 2),
        Paint()..color = cloth.madder,
      )
      ..restore();
  }

  void _dates(Canvas canvas) {
    // Palm frond behind.
    for (final (a, len, color) in [
      (-2.35, 44.0, cloth.leaf),
      (-0.80, 44.0, cloth.leaf),
      (-1.95, 50.0, cloth.groundLight),
      (-1.20, 50.0, cloth.groundLight),
      (-1.57, 54.0, cloth.leaf),
    ]) {
      canvas.patch(
        ClothCut.petal(const Offset(50, 60), a, 0, len, 7, belly: 0.55),
        color,
        edge: cloth.cream,
        edgeWidth: 1,
      );
    }
    // Dates heaped in the bowl.
    for (final (x, y, turn) in [
      (33.0, 52.0, 0.5),
      (67.0, 52.0, -0.5),
      (50.0, 46.0, 0.0),
    ]) {
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(turn);
      canvas
        ..patch(
          Path()..addOval(
            Rect.fromCenter(center: Offset.zero, width: 19, height: 28),
          ),
          cloth.madder,
          edge: cloth.ink,
          edgeWidth: 1.2,
        )
        ..stitches(
          Path()
            ..moveTo(0, -9)
            ..lineTo(0, 9),
          cloth.ochre,
          width: 1.4,
        )
        ..restore();
    }
    final bowl = Path()
      ..moveTo(10, 58)
      ..lineTo(90, 58)
      ..cubicTo(88, 82, 72, 90, 62, 90)
      ..lineTo(38, 90)
      ..cubicTo(28, 90, 12, 82, 10, 58)
      ..close();
    canvas.patch(bowl, cloth.indigo, edge: cloth.cream);
    canvas
      ..save()
      ..clipPath(bowl)
      ..drawRect(
        const Rect.fromLTWH(0, 58, 100, 8),
        Paint()..color = cloth.ochre,
      );
    for (var i = 0; i < 9; i++) {
      canvas.drawPath(
        ClothCut.petal(Offset(14 + i * 9, 60), math.pi / 2, 6, 22, 3.4),
        Paint()..color = cloth.cream,
      );
    }
    canvas.restore();
    canvas.patch(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(35, 90, 30, 5),
          const Radius.circular(2),
        ),
      ),
      cloth.ochre,
    );
  }

  void lantern(Canvas canvas) {
    // Ring and dome.
    canvas.drawCircle(
      const Offset(50, 9),
      5.5,
      Paint()
        ..color = cloth.ochre
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas
      ..patch(
        Path()
          ..moveTo(31, 33)
          ..cubicTo(33, 22, 46, 23, 50, 13)
          ..cubicTo(54, 23, 67, 22, 69, 33)
          ..close(),
        cloth.leaf,
        edge: cloth.ochre,
      )
      ..patch(
        Path()..addPolygon(const [
          Offset(25, 40),
          Offset(30, 32),
          Offset(70, 32),
          Offset(75, 40),
        ], true),
        cloth.ochre,
      );
    // Glass: three panes widening to the waist, as the brass ones do.
    const top = 40.0, bottom = 78.0;
    const upper = [27.0, 41.0, 59.0, 73.0];
    const lower = [35.0, 44.0, 56.0, 65.0];
    for (var i = 0; i < 3; i++) {
      canvas.patch(
        Path()..addPolygon([
          Offset(upper[i], top),
          Offset(upper[i + 1], top),
          Offset(lower[i + 1], bottom),
          Offset(lower[i], bottom),
        ], true),
        i == 1 ? cloth.cream : cloth.madder,
        edge: cloth.ochre,
        edgeWidth: 1.8,
      );
    }
    canvas.patch(
      ClothCut.petal(const Offset(50, 73), -math.pi / 2, 0, 27, 6, belly: 0.4),
      cloth.ochre,
      edge: cloth.madder,
      edgeWidth: 1.4,
    );
    for (final (x0, x1) in [(34.0, 39.5), (66.0, 60.5)]) {
      canvas.drawPath(
        ClothCut.diamond(Offset((x0 + x1) / 2, 57), math.pi / 2, 9, 3.4),
        Paint()..color = cloth.cream,
      );
    }
    // Foot.
    canvas
      ..patch(
        Path()..addPolygon(const [
          Offset(33, 78),
          Offset(67, 78),
          Offset(72, 85),
          Offset(28, 85),
        ], true),
        cloth.leaf,
        edge: cloth.ochre,
        edgeWidth: 1.4,
      )
      ..patch(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(24, 85, 52, 7),
            const Radius.circular(2),
          ),
        ),
        cloth.ochre,
      );
  }

  /// A closed mushaf in a sewn cover: an eight-pointed medallion inside a border, no text on it.
  void _mushaf(Canvas canvas) {
    final cover = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 8, 58, 80),
      const Radius.circular(4),
    );
    canvas
      ..patch(
        Path()..addRRect(cover.shift(const Offset(5, 4))),
        cloth.cream,
        edge: cloth.ochre,
        edgeWidth: 1,
      )
      ..patch(Path()..addRRect(cover), cloth.leaf, edge: cloth.ochre)
      ..stitches(Path()..addRRect(cover.deflate(5)), cloth.cream, width: 1.2);
    const c = Offset(49, 48);
    for (final corner in const [
      Offset(31, 20),
      Offset(67, 20),
      Offset(31, 76),
      Offset(67, 76),
    ]) {
      canvas.drawPath(
        ClothCut.star(corner, 4, 5, 2.2),
        Paint()..color = cloth.ochre,
      );
    }
    canvas
      ..patch(ClothCut.star(c, 8, 19, 13.5), cloth.madder, edge: cloth.cream)
      ..patch(ClothCut.star(c, 8, 9, 6.2), cloth.ochre)
      // The ribbon.
      ..patch(
        Path()..addPolygon(const [
          Offset(60, 90),
          Offset(66, 90),
          Offset(66, 99),
          Offset(63, 96),
          Offset(60, 99),
        ], true),
        cloth.madder,
      );
  }

  /// A prayer mat with its niche and fringe.
  void _mat(Canvas canvas) {
    for (var i = 0; i < 9; i++) {
      final x = 25.0 + i * 6.25;
      for (final y in [6.0, 89.0]) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, y + 5),
          Paint()
            ..color = cloth.ochre
            ..strokeWidth = 1.8,
        );
      }
    }
    const body = Rect.fromLTWH(21, 11, 58, 78);
    canvas
      ..patch(Path()..addRect(body), cloth.madder, edge: cloth.ochre)
      ..stitches(Path()..addRect(body.deflate(4.5)), cloth.cream, width: 1.2);
    final niche = Path()
      ..moveTo(31, 80)
      ..lineTo(31, 46)
      ..cubicTo(31, 34, 44, 32, 50, 21)
      ..cubicTo(56, 32, 69, 34, 69, 46)
      ..lineTo(69, 80)
      ..close();
    canvas
      ..patch(niche, cloth.indigo, edge: cloth.cream)
      ..drawLine(
        const Offset(50, 24),
        const Offset(50, 37),
        Paint()
          ..color = cloth.ochre
          ..strokeWidth = 1.2,
      )
      ..patch(
        ClothCut.diamond(const Offset(50, 43), 1.5708, 7, 4.6),
        cloth.ochre,
      )
      ..patch(ClothCut.star(const Offset(50, 67), 8, 9, 6), cloth.leaf)
      ..drawCircle(const Offset(50, 67), 2.6, Paint()..color = cloth.ochre);
  }

  /// A string of prayer beads with its tassel.
  void _beads(Canvas canvas) {
    const c = Offset(50, 40), n = 22;
    const rx = 36.0, ry = 32.0;
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
      Paint()
        ..color = cloth.ochre
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    for (var i = 1; i < n; i++) {
      final a = math.pi / 2 + i * 2 * math.pi / n;
      final marker = i == 7 || i == 15;
      canvas.patch(
        Path()..addOval(
          Rect.fromCircle(
            center: c + Offset(math.cos(a) * rx, math.sin(a) * ry),
            radius: marker ? 5 : 4.4,
          ),
        ),
        marker ? cloth.ochre : cloth.madder,
        edge: marker ? cloth.ink : cloth.cream,
        edgeWidth: 0.8,
      );
    }
    canvas
      ..patch(
        ClothCut.petal(const Offset(50, 67), math.pi / 2, 0, 15, 4.6),
        cloth.ochre,
        edge: cloth.ink,
        edgeWidth: 0.8,
      )
      ..patch(
        Path()..addPolygon(const [
          Offset(47, 82),
          Offset(53, 82),
          Offset(57, 98),
          Offset(43, 98),
        ], true),
        cloth.leaf,
        edge: cloth.cream,
        edgeWidth: 1,
      )
      ..stitches(
        Path()
          ..moveTo(50, 85)
          ..lineTo(50, 97),
        cloth.cream,
      );
  }

  void _flower(
    Canvas canvas,
    Offset c,
    double r,
    int petals,
    Color color,
    Color between,
  ) {
    for (var i = 0; i < petals; i++) {
      final a = -math.pi / 2 + (i + 0.5) * 2 * math.pi / petals;
      canvas.patch(ClothCut.petal(c, a, 2, r, 4), between);
    }
    for (var i = 0; i < petals; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / petals;
      canvas.patch(ClothCut.petal(c, a, 2, r, 4.6), color);
    }
  }

  @override
  bool shouldRepaint(ClothEmblemPainter old) =>
      old.figure != figure || old.cloth != cloth;
}
