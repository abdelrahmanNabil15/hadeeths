import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// The ceiling of a Ramadan tent seen from below: a khayameya rosette whose rings run off the
/// screen, and the tent's scalloped valance hanging over the page. [child] sits in the plain
/// cream centre of the rosette.
class RamadanTent extends StatelessWidget {
  const RamadanTent({super.key, required this.child});

  final Widget child;

  /// The rosette's centre below the status bar, and the tent's height below that centre.
  static const _centre = 138.0;
  static const _below = 200.0;

  /// Radius of the plain centre.
  static const hub = 66.0;

  /// How far the valance hangs below the band.
  static const valance = 34.0;

  /// Scallops along the valance: an odd number, so one hangs centred.
  static int scallops(double width) => (width / 43).round() | 1;

  @override
  Widget build(BuildContext context) {
    final cy = MediaQuery.paddingOf(context).top + _centre;
    return SizedBox(
      height: cy + _below,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _TentPainter(cy: cy, cloth: ClothColors.of(context)),
                ),
              ),
            ),
          ),
          Positioned(
            top: cy - hub,
            left: 0,
            right: 0,
            height: hub * 2,
            child: Center(
              child: SizedBox.square(dimension: hub * 2, child: child),
            ),
          ),
        ],
      ),
    );
  }
}

class _TentPainter extends CustomPainter {
  const _TentPainter({required this.cy, required this.cloth});

  final double cy;
  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final hem = size.height - RamadanTent.valance - 8;
    final c = Offset(size.width / 2, cy);
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width, hem));
    _ceiling(canvas, size, c);
    _rosette(canvas, c);
    _light(canvas, size, c);
    canvas
      ..weave(Rect.fromLTWH(0, 0, size.width, hem), const Color(0x0D000000))
      ..restore();
    _valance(canvas, size, hem);
  }

  /// The tent's panels, spreading from the rosette to the poles.
  void _ceiling(Canvas canvas, Size size, Offset c) {
    canvas.drawRect(Offset.zero & size, Paint()..color = cloth.ground);
    const n = 16;
    final far = size.width + size.height;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / n;
      const half = math.pi / n;
      if (i.isEven) {
        canvas.drawPath(
          ClothCut.wedge(c, a - half, a + half, 180, far),
          Paint()..color = cloth.groundLight,
        );
      }
      final seam = a + half;
      canvas.stitches(
        Path()
          ..moveTo(
            ClothCut.polar(c, 196, seam).dx,
            ClothCut.polar(c, 196, seam).dy,
          )
          ..lineTo(
            ClothCut.polar(c, far, seam).dx,
            ClothCut.polar(c, far, seam).dy,
          ),
        cloth.ochre.withValues(alpha: 0.55),
      );
      // A tall leaf in every panel, a small one inside it.
      canvas
        ..patch(
          ClothCut.petal(c, a, 212, 300, 17),
          i.isEven ? cloth.madder : cloth.indigo,
          edge: cloth.cream,
        )
        ..patch(ClothCut.petal(c, a, 224, 276, 6), cloth.ochre);
    }
  }

  /// A lamp hangs at the middle: the cloth is bright around it, falls away towards the poles, and
  /// sags between its ribs, so each rib carries a fold of shade.
  void _light(Canvas canvas, Size size, Offset c) {
    const ribs = 16;
    final all = Offset.zero & size;
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(all)
      ..addOval(Rect.fromCircle(center: c, radius: RamadanTent.hub + 5));
    canvas
      ..drawPath(
        outside,
        Paint()
          ..shader = SweepGradient(
            colors: [
              for (var i = 0; i < ribs; i++) ...const [
                Color(0x4D000000),
                Color(0x00000000),
                Color(0x1FFFF1CF),
                Color(0x00000000),
              ],
              const Color(0x4D000000),
            ],
            // Ribs run between the petals.
            transform: const GradientRotation(-math.pi / 2 + math.pi / ribs),
          ).createShader(Rect.fromCircle(center: c, radius: 200)),
      )
      ..drawRect(
        all,
        Paint()
          ..blendMode = BlendMode.softLight
          ..shader = const RadialGradient(
            colors: [Color(0x00FFD98A), Color(0x99FFD98A), Color(0x00FFD98A)],
            stops: [0.3, 0.36, 0.75],
          ).createShader(Rect.fromCircle(center: c, radius: 200)),
      )
      ..drawRect(
        all,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x00000000), Color(0x00000000), Color(0x80000000)],
            stops: [0, 0.42, 1],
          ).createShader(Rect.fromCircle(center: c, radius: 290)),
      );
  }

  void _rosette(Canvas canvas, Offset c) {
    const n = 16;
    const step = 2 * math.pi / n;
    double at(int i) => -math.pi / 2 + i * step;

    // Outer band, with a chain of diamonds.
    canvas.patch(
      ClothCut.ring(c, 184, 200),
      cloth.madder,
      edge: cloth.cream,
      edgeWidth: 1.8,
    );
    for (var i = 0; i < n * 3; i++) {
      final a = i * step / 3;
      canvas.drawPath(
        ClothCut.diamond(ClothCut.polar(c, 192, a), a + math.pi / 2, 7, 3.4),
        Paint()..color = i % 3 == 0 ? cloth.ochre : cloth.cream,
      );
    }

    // Between the big petals: indigo darts pointing in from the band.
    for (var i = 0; i < n; i++) {
      canvas.patch(
        ClothCut.petal(c, at(i) + step / 2, 180, 138, 12, belly: 0.3),
        cloth.indigo,
        edge: cloth.cream,
        edgeWidth: 1.4,
      );
    }
    // The big petals, each with a flower bud sewn on it.
    for (var i = 0; i < n; i++) {
      final a = at(i);
      canvas
        ..patch(
          ClothCut.petal(c, a, 112, 180, 19),
          cloth.leaf,
          edge: cloth.cream,
          stitch: cloth.cream.withValues(alpha: 0.4),
        )
        ..patch(
          ClothCut.petal(c, a, 126, 164, 8),
          cloth.madder,
          edge: cloth.ochre,
          edgeWidth: 1.2,
        );
    }

    // Middle band.
    canvas.patch(
      ClothCut.ring(c, 112, 122),
      cloth.ochre,
      edge: cloth.cream,
      edgeWidth: 1.4,
    );
    for (var i = 0; i < n * 2; i++) {
      final a = i * step / 2;
      canvas.drawPath(
        ClothCut.diamond(ClothCut.polar(c, 117, a), a + math.pi / 2, 5, 2.6),
        Paint()..color = cloth.ink,
      );
    }

    // The inner flower: indigo behind, madder in front.
    canvas.drawCircle(c, 111, Paint()..color = cloth.ground);
    for (var i = 0; i < n; i++) {
      canvas.patch(
        ClothCut.petal(c, at(i) + step / 2, 60, 110, 11, belly: 0.5),
        cloth.indigo,
        edge: cloth.cream,
        edgeWidth: 1.4,
      );
    }
    for (var i = 0; i < n; i++) {
      final a = at(i);
      canvas
        ..patch(
          ClothCut.petal(c, a, 58, 104, 11.5, belly: 0.48),
          cloth.madder,
          edge: cloth.cream,
          edgeWidth: 1.4,
        )
        ..drawPath(
          ClothCut.diamond(ClothCut.polar(c, 85, a), a, 7, 2.8),
          Paint()..color = cloth.ochre,
        );
    }

    // The plain centre.
    canvas
      ..patch(
        Path()
          ..addOval(Rect.fromCircle(center: c, radius: RamadanTent.hub + 5)),
        cloth.ochre,
      )
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: RamadanTent.hub)),
        cloth.cream,
      )
      ..stitches(
        Path()
          ..addOval(Rect.fromCircle(center: c, radius: RamadanTent.hub - 5)),
        cloth.madder.withValues(alpha: 0.7),
        width: 1.2,
        dash: 4,
        gap: 3,
      );
  }

  /// The hem: a braided band and a row of pointed scallops with their tassels.
  void _valance(Canvas canvas, Size size, double hem) {
    final count = RamadanTent.scallops(size.width);
    final w = size.width / count;
    final tips = <Path>[];
    final fold = Path();
    for (var i = 0; i < count; i++) {
      final x = i * w, m = x + w / 2;
      const y1 = RamadanTent.valance - 6;
      final tip = Path()
        ..moveTo(x, hem - 2)
        ..lineTo(x, hem + y1 * 0.3)
        ..cubicTo(x, hem + y1 * 0.78, m - w * 0.16, hem + y1 * 0.7, m, hem + y1)
        ..cubicTo(
          m + w * 0.16,
          hem + y1 * 0.7,
          x + w,
          hem + y1 * 0.78,
          x + w,
          hem + y1 * 0.3,
        )
        ..lineTo(x + w, hem - 2)
        ..close();
      tips.add(tip);
      fold.addPath(tip, Offset.zero);
    }
    // The cloth hangs clear of the page.
    canvas.drawPath(
      fold.shift(const Offset(0, 7)),
      Paint()
        ..color = const Color(0x38000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    for (var i = 0; i < count; i++) {
      final m = i * w + w / 2;
      final odd = (i - count ~/ 2).isOdd;
      canvas
        ..patch(
          tips[i],
          odd ? cloth.cream : cloth.madder,
          edge: odd ? cloth.madder : cloth.cream,
          edgeWidth: 1.4,
        )
        ..drawPath(
          ClothCut.petal(Offset(m, hem), math.pi / 2, 4, 21, 4.6),
          Paint()..color = odd ? cloth.leaf : cloth.ochre,
        )
        ..drawCircle(
          Offset(m, hem + RamadanTent.valance - 3),
          2.6,
          Paint()..color = cloth.ochre,
        );
    }
    // Each scallop curves away at its sides and sits in the shade of the band.
    for (var i = 0; i < count; i++) {
      final box = Rect.fromLTWH(i * w, hem, w, RamadanTent.valance);
      canvas
        ..drawPath(
          tips[i],
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0x47000000),
                Color(0x00000000),
                Color(0x1AFFFFFF),
                Color(0x00000000),
                Color(0x47000000),
              ],
            ).createShader(box),
        )
        ..drawPath(
          tips[i],
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x59000000), Color(0x00000000)],
              stops: [0, 0.4],
            ).createShader(box),
        );
    }
    final band = Rect.fromLTWH(-4, hem - 14, size.width + 8, 15);
    canvas.patch(
      Path()..addRect(band),
      cloth.indigo,
      edge: cloth.ochre,
      edgeWidth: 2,
    );
    final links = count * 2;
    for (var i = 0; i <= links; i++) {
      canvas.drawPath(
        ClothCut.diamond(Offset(i * w / 2, band.center.dy), 0, 8, 3.6),
        Paint()..color = i.isEven ? cloth.cream : cloth.ochre,
      );
    }
  }

  @override
  bool shouldRepaint(_TentPainter old) => old.cy != cy || old.cloth != cloth;
}

/// Lanterns hanging from the valance, two at each side of [child] (a title). When the title's
/// longest word would run into them, it moves below them instead.
///
/// A tap lights a lantern or puts it out. It is a small pleasure and changes nothing else, so
/// screen readers skip it.
class TentLanterns extends StatelessWidget {
  const TentLanterns({
    super.key,
    required this.longestWord,
    required this.child,
  });

  /// The width of the widest piece of [child] that cannot wrap.
  final double longestWord;
  final Widget child;

  static const height = 96.0;

  /// The width the lanterns take at each side.
  static const _lane = 80.0;

  /// From the row's top up to the valance's tassels.
  static const _tassel = 9.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final w = width / RamadanTent.scallops(width);
      final room = width - 2 * _lane;
      final beside = longestWord <= room;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          // Each hangs from a tassel; no two are at the same height. The large ones start lit.
          for (final (x, cord, field, lit) in [
            (w * 0.5, 22.0, 86.0, true),
            (w * 1.5, 10.0, 56.0, false),
            (width - w * 1.5, 26.0, 56.0, false),
            (width - w * 0.5, 9.0, 86.0, true),
          ])
            Positioned(
              top: -_tassel,
              left: x - w / 2,
              width: w,
              height: height + _tassel,
              child: _Lantern(cord: cord, field: field, startsLit: lit),
            ),
          Padding(
            padding: beside
                ? const EdgeInsets.symmetric(horizontal: _lane)
                : const EdgeInsets.fromLTRB(24, height, 24, 0),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: beside ? height : 0),
              child: Center(heightFactor: beside ? null : 1, child: child),
            ),
          ),
        ],
      );
    },
  );
}

class _Lantern extends StatefulWidget {
  const _Lantern({
    required this.cord,
    required this.field,
    required this.startsLit,
  });

  final double cord;
  final double field;
  final bool startsLit;

  @override
  State<_Lantern> createState() => _LanternState();
}

class _LanternState extends State<_Lantern> {
  late bool _lit = widget.startsLit;

  void _toggle() {
    const SystemHaptics().selection();
    setState(() => _lit = !_lit);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _lit ? 1 : 0),
        duration: context.motion(AppMotion.emphasis),
        curve: AppMotion.enter,
        builder: (context, light, _) => RepaintBoundary(
          child: CustomPaint(
            painter: _LanternPainter(
              cloth: ClothColors.of(context),
              cord: widget.cord,
              field: widget.field,
              light: light,
            ),
          ),
        ),
      ),
    ),
  );
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter({
    required this.cloth,
    required this.cord,
    required this.field,
    required this.light,
  });

  final ClothColors cloth;
  final double cord;
  final double field;

  /// From 0 (out) to 1 (lit).
  final double light;

  static const _flame = Color(0xFFFFC14D);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, 0)
      // The touch sets it swinging once; still at both ends.
      ..rotate(math.sin(light * 2 * math.pi) * 0.07)
      ..drawLine(
        Offset.zero,
        Offset(0, cord + field * 0.04),
        Paint()
          ..color = cloth.ochre
          ..strokeWidth = 1.4,
      );
    // Its light on the page.
    final glow = Rect.fromCircle(
      center: Offset(0, cord + field * 0.58),
      radius: field * (0.4 + 0.3 * light),
    );
    canvas
      ..drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _flame.withValues(alpha: 0.6 * light),
              _flame.withValues(alpha: 0.2 * light),
              _flame.withValues(alpha: 0),
            ],
            stops: const [0.1, 0.5, 1],
          ).createShader(glow),
      )
      ..translate(-field / 2, cord)
      ..scale(field / 100);
    _EmblemPainter(RamadanEmblem.imsakiya, cloth)._lantern(canvas);
    // The panes: dark when it is out, the flame through them when it is lit.
    final panes = Path()
      ..addPolygon(const [
        Offset(27, 40),
        Offset(73, 40),
        Offset(65, 78),
        Offset(35, 78),
      ], true);
    final lit = Rect.fromCircle(center: const Offset(50, 60), radius: 24);
    canvas
      ..drawPath(
        panes,
        Paint()..color = Color.fromRGBO(24, 14, 10, 0.5 * (1 - light)),
      )
      ..drawOval(
        lit,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFB845).withValues(alpha: 0.5 * light),
              const Color(0x00FFB845),
            ],
          ).createShader(lit),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LanternPainter old) =>
      old.light != light ||
      old.cloth != cloth ||
      old.cord != cord ||
      old.field != field;
}

/// Which preparation item a [ClothEmblem] stands for.
enum RamadanEmblem { bag, qada, imsakiya }

/// The item's own picture, cut and sewn from the same cloth as the tent.
class ClothEmblem extends StatelessWidget {
  const ClothEmblem(this.emblem, {super.key, required this.size});

  final RamadanEmblem emblem;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _EmblemPainter(emblem, ClothColors.of(context)),
      ),
    ),
  );
}

/// Drawn on a 100 by 100 field.
class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.emblem, this.cloth);

  final RamadanEmblem emblem;
  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    switch (emblem) {
      case RamadanEmblem.bag:
        _bag(canvas);
      case RamadanEmblem.qada:
        _dates(canvas);
      case RamadanEmblem.imsakiya:
        _lantern(canvas);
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
    _lantern(canvas);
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

  void _lantern(Canvas canvas) {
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
  bool shouldRepaint(_EmblemPainter old) =>
      old.emblem != emblem || old.cloth != cloth;
}
