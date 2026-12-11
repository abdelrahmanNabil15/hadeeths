import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The band at the head of a sura, in the manner of an illuminated mushaf: a jewelled gold frame
/// the full width of the text, a lobed cartouche at its centre holding the sura's name, and on
/// either side a scrolling arabesque vine that ends in an eight-pointed rosette. Drawn by the app
/// (no artwork files), so it is sharp at any size and follows the theme.
///
/// The name is the King Fahd Complex's calligraphy of "sura" and the sura's name, from its QCF V2
/// sura-name font, once that font is loaded (see [MushafFontsScope]); until then, or without it,
/// the name is set in the bundled KFGQPC Hafs font. It is always in Arabic as in the print, and
/// read out in the interface language; nothing here is Quran text.
///
/// It is as wide as it is given; [height] defaults to a ninth of that, and in the 15-line layout
/// is exactly one line.
class MushafSuraHeader extends StatefulWidget {
  const MushafSuraHeader({super.key, required this.sura, this.height});

  final int sura;
  final double? height;

  /// The glyph of [sura]'s name in the QCF V2 sura-name font: U+E000 plus the sura's number read
  /// as if it were hexadecimal (sura 10 is U+E010, sura 114 U+E114).
  static String nameGlyph(int sura) =>
      String.fromCharCode(0xE000 + int.parse('$sura', radix: 16));

  @override
  State<MushafSuraHeader> createState() => _MushafSuraHeaderState();
}

class _MushafSuraHeaderState extends State<MushafSuraHeader> {
  String? _family;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fonts = MushafFontsScope.maybeOf(context);
    if (fonts == null || _family != null) return;
    _family = fonts.loadedSuraNamesFamily;
    if (_family != null) return;
    fonts.loadSuraNames().then(
      (family) {
        if (mounted) setState(() => _family = family);
      },
      // Offline, or not the expected font: the name stays in the Hafs font.
      onError: (Object _) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = Theme.of(context).colorScheme.onSurface;
    final family = _family;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final h = widget.height ?? width / 9;
        final name = family != null
            ? QcfGlyphs(
                MushafSuraHeader.nameGlyph(widget.sura),
                style: TextStyle(
                  fontFamily: family,
                  fontSize: h * 0.9,
                  height: 1,
                  color: ink,
                ),
              )
            : Text(
                'سورة ${SuraNames.arabic(widget.sura)}',
                textDirection: TextDirection.rtl,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: 'KFGQPCHafs',
                  fontSize: h * 0.5,
                  height: 1.1,
                  color: ink,
                ),
              );
        return Semantics(
          container: true,
          header: true,
          label: context.l10n.quranSuraTitle(suraName(context, widget.sura)),
          excludeSemantics: true,
          child: CustomPaint(
            size: Size(width, h),
            painter: SuraHeaderPainter(
              gold: colors.gold,
              wash: colors.goldSoft,
              surface: colors.readingSurface,
            ),
            child: SizedBox(
              width: width,
              height: h,
              child: Center(
                child: SizedBox(
                  width: width * SuraHeaderPainter.cartoucheShare * 0.72,
                  height: h * (family != null ? 0.92 : 0.74),
                  child: FittedBox(child: name),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Paints the sura band (see [MushafSuraHeader]); public so the page frame and tests can use it.
class SuraHeaderPainter extends CustomPainter {
  const SuraHeaderPainter({
    required this.gold,
    required this.wash,
    required this.surface,
  });

  final Color gold;
  final Color wash;
  final Color surface;

  /// The cartouche's share of the band's width.
  static const cartoucheShare = 0.44;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;
    final rule = (h * 0.045).clamp(0.7, 2.4);
    Paint stroke(double width, [double alpha = 1]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = gold.withValues(alpha: alpha);
    final fill = Paint()..color = gold;
    final ground = Paint()..color = surface;

    // 1. The band: a softly lit gold wash in a double frame, with a row of beads between the two
    // rules like a jewelled border.
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(rule / 2, h * 0.07, w - rule, h * 0.86),
      Radius.circular(h * 0.16),
    );
    canvas.drawRRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            wash.withValues(alpha: 0.22),
            wash.withValues(alpha: 0.62),
            wash.withValues(alpha: 0.22),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(band.outerRect),
    );
    canvas.drawRRect(band, stroke(rule));
    final inner = band.deflate(h * 0.13);
    canvas.drawRRect(inner, stroke(rule * 0.5));
    final beadGap = h * 0.065;
    final beadR = h * 0.022;
    final beadsTop = band.top + beadGap;
    final beadsBottom = band.bottom - beadGap;
    final step = h * 0.13;
    for (
      var x = band.left + band.tlRadiusX;
      x <= band.right - band.trRadiusX;
      x += step
    ) {
      canvas.drawCircle(Offset(x, beadsTop), beadR, fill);
      canvas.drawCircle(Offset(x, beadsBottom), beadR, fill);
    }

    // 2. The side panels: from the cartouche outwards, a scrolling vine with curled leaves, ending
    // in an eight-pointed rosette near each end of the band.
    final half = w * cartoucheShare / 2;
    final rosetteR = h * 0.27;
    for (final side in [-1.0, 1.0]) {
      final start = w / 2 + side * (half + h * 0.12);
      final rosetteX = side < 0
          ? inner.left + rosetteR + h * 0.1
          : inner.right - rosetteR - h * 0.1;
      final end = rosetteX - side * (rosetteR + h * 0.08);
      _vine(canvas, start, end, cy, h, side, stroke(rule * 0.6), fill);

      final centre = Offset(rosetteX, cy);
      canvas.drawCircle(centre, rosetteR, ground);
      canvas.drawCircle(centre, rosetteR, stroke(rule * 0.7));
      canvas.drawCircle(centre, rosetteR * 0.84, stroke(rule * 0.35, 0.7));
      canvas.drawPath(eightPointStar(centre, rosetteR * 0.74), fill);
      canvas.drawPath(eightPointStar(centre, rosetteR * 0.42), ground);
      canvas.drawCircle(centre, rosetteR * 0.16, fill);
    }

    // 3. The cartouche: a long medallion whose ends swell into a lobe and come to a point, with a
    // trefoil finial beyond each point.
    final left = w / 2 - half;
    final right = w / 2 + half;
    final cartouche = _cartouche(left, right, cy, h);
    canvas.drawShadow(cartouche, gold.withValues(alpha: 0.5), h * 0.05, false);
    canvas.drawPath(cartouche, ground);
    canvas.drawPath(cartouche, stroke(rule * 1.1));
    final innerCartouche = _cartouche(
      left + h * 0.1,
      right - h * 0.1,
      cy,
      h * 0.8,
    );
    canvas.drawPath(innerCartouche, stroke(rule * 0.45, 0.85));
    for (final side in [-1.0, 1.0]) {
      final tip = Offset(side < 0 ? left : right, cy);
      _trefoil(canvas, tip, side, h, fill);
    }
  }

  /// The cartouche's outline between its [left] and [right] points, [h] tall: straight top and
  /// bottom edges, and at each end a rounded shoulder that narrows, concave, to a point.
  static Path _cartouche(double left, double right, double cy, double h) {
    final top = cy - h * 0.37;
    final bottom = cy + h * 0.37;
    final lobe = h * 0.6;
    final path = Path()..moveTo(left + lobe * 1.15, top);
    path.lineTo(right - lobe * 1.15, top);
    for (final (tip, dir) in [(right, -1.0), (left, 1.0)]) {
      final down = dir < 0 ? 1.0 : -1.0;
      final from = cy - down * h * 0.37;
      final to = cy + down * h * 0.37;
      // Shoulder out, pinch in to the point, and back the same way on the other side.
      path
        ..cubicTo(
          tip + dir * lobe * 0.35,
          from,
          tip + dir * lobe * 0.12,
          cy - down * h * 0.3,
          tip + dir * lobe * 0.3,
          cy - down * h * 0.13,
        )
        ..quadraticBezierTo(
          tip + dir * lobe * 0.16,
          cy - down * h * 0.03,
          tip,
          cy,
        )
        ..quadraticBezierTo(
          tip + dir * lobe * 0.16,
          cy + down * h * 0.03,
          tip + dir * lobe * 0.3,
          cy + down * h * 0.13,
        )
        ..cubicTo(
          tip + dir * lobe * 0.12,
          cy + down * h * 0.3,
          tip + dir * lobe * 0.35,
          to,
          tip + dir * lobe * 1.15,
          to,
        );
      if (dir < 0) path.lineTo(left + lobe * 1.15, bottom);
    }
    return path..close();
  }

  /// Three small petals and a bead beyond the cartouche's point, facing outwards ([side]).
  static void _trefoil(
    Canvas canvas,
    Offset tip,
    double side,
    double h,
    Paint fill,
  ) {
    final r = h * 0.075;
    final out = tip.dx + side * r * 1.6;
    canvas.drawCircle(Offset(out, tip.dy), r * 0.9, fill);
    for (final dy in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(tip.dx + side * r * 0.75, tip.dy + dy * r * 1.15),
        r * 0.6,
        fill,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(out + side * r * 0.6, tip.dy - r * 0.55)
        ..lineTo(out + side * r * 2.6, tip.dy)
        ..lineTo(out + side * r * 0.6, tip.dy + r * 0.55)
        ..close(),
      fill,
    );
  }

  /// A guilloche from [from] to [to] along the band's midline: two stems waving in opposite
  /// phase, crossing at a gold lozenge, each eye between them holding a small four-petalled
  /// flower, and a curled leaf thrown outwards from every crest.
  static void _vine(
    Canvas canvas,
    double from,
    double to,
    double cy,
    double h,
    double side,
    Paint stem,
    Paint fill,
  ) {
    final length = (to - from).abs();
    if (length < h * 0.6) return;
    final eyes = math.max(1, (length / (h * 0.95)).round());
    final eye = length / eyes;
    final amp = h * 0.2;
    for (final phase in [-1.0, 1.0]) {
      final path = Path()..moveTo(from, cy);
      for (var i = 0; i < eyes; i++) {
        final x0 = from + side * eye * i;
        final x1 = x0 + side * eye;
        path.cubicTo(
          x0 + side * eye * 0.3,
          cy + phase * amp * 1.33,
          x1 - side * eye * 0.3,
          cy + phase * amp * 1.33,
          x1,
          cy,
        );
        // The leaf, curling outwards from the crest towards the band's end.
        final crest = Offset(x0 + side * eye * 0.5, cy + phase * amp);
        final tip = Offset(crest.dx + side * eye * 0.3, cy + phase * h * 0.3);
        canvas.drawPath(
          Path()
            ..moveTo(crest.dx, crest.dy)
            ..quadraticBezierTo(
              crest.dx + side * eye * 0.02,
              tip.dy,
              tip.dx,
              tip.dy,
            ),
          stem,
        );
        canvas.drawPath(_leaf(tip, side, phase, h * 0.075), fill);
      }
      canvas.drawPath(path, stem);
    }
    for (var i = 0; i <= eyes; i++) {
      final x = from + side * eye * i;
      // A lozenge where the stems cross.
      final d = h * 0.06;
      canvas.drawPath(
        Path()
          ..moveTo(x, cy - d)
          ..lineTo(x + d * 0.75, cy)
          ..lineTo(x, cy + d)
          ..lineTo(x - d * 0.75, cy)
          ..close(),
        fill,
      );
      if (i == eyes) break;
      // A small flower in the eye.
      final c = Offset(x + side * eye * 0.5, cy);
      final r = h * 0.05;
      for (var k = 0; k < 4; k++) {
        final a = k * math.pi / 2 + math.pi / 4;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * r,
          r * 0.62,
          fill,
        );
      }
    }
  }

  /// A teardrop leaf at [at], its point towards the outer end of the band.
  static Path _leaf(Offset at, double side, double up, double r) => Path()
    ..moveTo(at.dx - side * r, at.dy)
    ..quadraticBezierTo(
      at.dx - side * r * 0.2,
      at.dy + up * r * 1.1,
      at.dx + side * r * 1.4,
      at.dy,
    )
    ..quadraticBezierTo(
      at.dx - side * r * 0.2,
      at.dy - up * r * 1.1,
      at.dx - side * r,
      at.dy,
    )
    ..close();

  @override
  bool shouldRepaint(SuraHeaderPainter old) =>
      old.gold != gold || old.wash != wash || old.surface != surface;
}
