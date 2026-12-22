import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// What is sewn on the ceiling around a [RamadanTent]'s child.
enum TentOrnament {
  /// The full rosette, with a plain cream centre of radius [RamadanTent.hub] for the child.
  rosette,

  /// A ring of leaves, leaving the middle clear for a picture.
  leaves,

  /// Half a rosette standing on the hem like the sun on the horizon.
  sun,
}

/// The ceiling of a Ramadan tent seen from below: khayameya whose rings run off the screen, and
/// the tent's scalloped valance hanging over the page. [child] sits in the middle, [centre] below
/// the status bar; the tent ends [below] that.
class RamadanTent extends StatelessWidget {
  const RamadanTent({
    super.key,
    this.ornament = TentOrnament.rosette,
    this.centre = 138,
    this.below = 200,
    this.childSize = hub * 2,
    this.child,
  });

  final TentOrnament ornament;
  final double centre;
  final double below;
  final double childSize;
  final Widget? child;

  /// Radius of the rosette's plain centre.
  static const hub = 66.0;

  /// How far the valance hangs below the band.
  static const valance = 34.0;

  /// Scallops along the valance: an odd number, so one hangs centred.
  static int scallops(double width) => (width / 43).round() | 1;

  @override
  Widget build(BuildContext context) {
    final cy = MediaQuery.paddingOf(context).top + centre;
    return SizedBox(
      height: cy + below,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: TentPainter(
                    cy: cy,
                    cloth: ClothColors.of(context),
                    ornament: ornament,
                  ),
                ),
              ),
            ),
          ),
          if (child != null)
            Positioned(
              top: cy - childSize / 2,
              left: 0,
              right: 0,
              height: childSize,
              child: Center(
                child: SizedBox.square(dimension: childSize, child: child),
              ),
            ),
        ],
      ),
    );
  }
}

/// Paints the tent. With [ornament] null, only the plain cloth and the valance.
class TentPainter extends CustomPainter {
  const TentPainter({required this.cy, required this.cloth, this.ornament});

  final double cy;
  final ClothColors cloth;
  final TentOrnament? ornament;

  @override
  void paint(Canvas canvas, Size size) {
    final hem = size.height - RamadanTent.valance - 8;
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width, hem));
    switch (ornament) {
      case TentOrnament.rosette:
        final c = Offset(size.width / 2, cy);
        _ceiling(canvas, size, c, ring: 212);
        _rosette(canvas, c);
        _light(canvas, size, c, clear: RamadanTent.hub + 5);
      case TentOrnament.leaves:
        final c = Offset(size.width / 2, cy);
        _ceiling(canvas, size, c, ring: 112);
        _light(canvas, size, c);
      case TentOrnament.sun:
        final c = Offset(size.width / 2, hem - 12);
        const scale = 0.62;
        _ceiling(canvas, size, c, ring: 212 * scale + 4);
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..scale(scale);
        _rosette(canvas, Offset.zero);
        canvas.restore();
        _light(canvas, size, c, clear: (RamadanTent.hub + 5) * scale);
      case null:
        canvas.drawRect(Offset.zero & size, Paint()..color = cloth.ground);
    }
    canvas
      ..weave(Rect.fromLTWH(0, 0, size.width, hem), const Color(0x0D000000))
      ..restore();
    paintValance(canvas, cloth, size.width, hem);
  }

  /// Plain panels with their folds and no figures, for behind a title.
  static void plain(Canvas canvas, ClothColors cloth, Size size) {
    final painter = TentPainter(cy: 0, cloth: cloth);
    final c = Offset(size.width / 2, size.height);
    painter
      .._ceiling(canvas, size, c)
      .._light(canvas, size, c);
    canvas.weave(Offset.zero & size, const Color(0x0D000000));
  }

  /// The tent's panels, spreading from the rosette to the poles.
  void _ceiling(Canvas canvas, Size size, Offset c, {double? ring}) {
    canvas.drawRect(Offset.zero & size, Paint()..color = cloth.ground);
    const n = 16;
    final far = size.width + size.height;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / n;
      const half = math.pi / n;
      if (i.isEven) {
        canvas.drawPath(
          ClothCut.wedge(c, a - half, a + half, (ring ?? 32) - 32, far),
          Paint()..color = cloth.groundLight,
        );
      }
      final seam = a + half;
      canvas.stitches(
        Path()
          ..moveTo(
            ClothCut.polar(c, (ring ?? 16) - 16, seam).dx,
            ClothCut.polar(c, (ring ?? 16) - 16, seam).dy,
          )
          ..lineTo(
            ClothCut.polar(c, far, seam).dx,
            ClothCut.polar(c, far, seam).dy,
          ),
        cloth.ochre.withValues(alpha: 0.55),
      );
      if (ring == null) continue;
      // A tall leaf in every panel, a small one inside it.
      canvas
        ..patch(
          ClothCut.petal(c, a, ring, ring + 88, 17),
          i.isEven ? cloth.madder : cloth.indigo,
          edge: cloth.cream,
        )
        ..patch(ClothCut.petal(c, a, ring + 12, ring + 64, 6), cloth.ochre);
    }
  }

  /// A lamp hangs at the middle: the cloth is bright around it, falls away towards the poles, and
  /// sags between its ribs, so each rib carries a fold of shade.
  void _light(Canvas canvas, Size size, Offset c, {double clear = 0}) {
    const ribs = 16;
    final all = Offset.zero & size;
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(all)
      ..addOval(Rect.fromCircle(center: c, radius: clear));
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

  @override
  bool shouldRepaint(TentPainter old) =>
      old.cy != cy || old.cloth != cloth || old.ornament != ornament;
}

/// The tent's edge: a braided band ending at [hem] and a row of pointed scallops with their
/// tassels under it. [size] scales its height (1 is the full tent's).
void paintValance(
  Canvas canvas,
  ClothColors cloth,
  double width,
  double hem, {
  double size = 1,
}) {
  canvas
    ..save()
    ..translate(0, hem)
    ..scale(size)
    ..translate(0, -hem);
  _valance(canvas, cloth, Size(width / size, 0), hem);
  canvas.restore();
}

void _valance(Canvas canvas, ClothColors cloth, Size size, double hem) {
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

/// A page's title with [TentLanterns] around it.
class LanternTitle extends StatelessWidget {
  const LanternTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppFonts.editorial,
      fontSize: 38,
      height: 1.25,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final longestWord = painter.minIntrinsicWidth;
    painter.dispose();
    return TentLanterns(
      longestWord: longestWord,
      child: Semantics(
        header: true,
        child: Text(title, textAlign: TextAlign.center, style: style),
      ),
    );
  }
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

  @override
  void paint(Canvas canvas, Size size) => paintLantern(
    canvas,
    cloth,
    Offset(size.width / 2, 0),
    cord: cord,
    field: field,
    light: light,
    // The touch sets it swinging once; still at both ends.
    swing: math.sin(light * 2 * math.pi) * 0.07,
  );

  @override
  bool shouldRepaint(_LanternPainter old) =>
      old.light != light ||
      old.cloth != cloth ||
      old.cord != cord ||
      old.field != field;
}

/// A lantern hanging from [top] on a [cord], drawn on a square [field] wide, with its glow.
/// [light] runs from 0 (out) to 1 (lit); [swing] turns it about its hook.
void paintLantern(
  Canvas canvas,
  ClothColors cloth,
  Offset top, {
  required double cord,
  required double field,
  double light = 1,
  double swing = 0,
}) {
  const flame = Color(0xFFFFC14D);
  canvas
    ..save()
    ..translate(top.dx, top.dy)
    ..rotate(swing)
    ..drawLine(
      Offset.zero,
      Offset(0, cord + field * 0.04),
      Paint()
        ..color = cloth.ochre
        ..strokeWidth = 1.4,
    );
  // Its light on what is behind it.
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
            flame.withValues(alpha: 0.6 * light),
            flame.withValues(alpha: 0.2 * light),
            flame.withValues(alpha: 0),
          ],
          stops: const [0.1, 0.5, 1],
        ).createShader(glow),
    )
    ..translate(-field / 2, cord)
    ..scale(field / 100);
  ClothEmblemPainter(ClothFigure.lantern, cloth).lantern(canvas);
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

/// A screen inside the tent: [tent] on top, [children] on the page under it, and [bottom] fixed
/// under them. When the tent has scrolled away its edge stays at the top with the [title] on it,
/// so the status bar and the buttons always lie on cloth.
class TentScaffold extends StatefulWidget {
  const TentScaffold({
    super.key,
    required this.title,
    required this.tent,
    required this.children,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final RamadanTent tent;

  /// Full width; pad what is not cloth with [TentPage].
  final List<Widget> children;

  final List<TentAction> actions;
  final Widget? bottom;

  @override
  State<TentScaffold> createState() => _TentScaffoldState();
}

class _TentScaffoldState extends State<TentScaffold> {
  bool _pinned = false;

  /// The strip's height below the status bar.
  static const _strip = kToolbarHeight + RamadanTent.valance + 8;

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    // The strip takes over exactly when the tent's own edge reaches its place.
    final pinned =
        notification.metrics.pixels >=
        widget.tent.centre + widget.tent.below - _strip;
    if (pinned != _pinned) setState(() => _pinned = pinned);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = widget.bottom;
    final list = ListView(
      padding: bottom == null
          ? EdgeInsets.zero.withBottomInset(context)
          : const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [widget.tent, ...widget.children],
    );
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: list,
                  ),
                ),
                ?bottom,
              ],
            ),
            if (_pinned)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: top + _strip,
                child: CustomPaint(
                  painter: TentPainter(cy: 0, cloth: cloth),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(72, top, 72, 0),
                      child: SizedBox(
                        height: kToolbarHeight - 14,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.title,
                            style: TextStyle(
                              fontFamily: AppFonts.editorial,
                              fontSize: AppTextSize.title,
                              fontWeight: FontWeight.w700,
                              color: cloth.cream,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: top,
              left: AppSpacing.sm,
              right: AppSpacing.sm,
              child: Row(
                children: [
                  if (ModalRoute.of(context)?.canPop ?? false)
                    TentAction(
                      child: BackButton(
                        color: cloth.cream,
                        style: TentAction.style,
                      ),
                    ),
                  const Spacer(),
                  ...widget.actions,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A button on a small round of the tent's own cloth, so it stays clear of the pattern under it.
class TentAction extends StatelessWidget {
  const TentAction({super.key, required this.child});

  /// An icon button in [ClothColors.cream] with [style].
  final Widget child;

  static final style = IconButton.styleFrom(
    minimumSize: const Size.square(AppSizes.minTouchTarget),
  );

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cloth.ground,
        border: Border.all(color: cloth.ochre, width: AppBorders.emphasis),
      ),
      child: child,
    );
  }
}

/// The page's margins and longest line, for a child of [TentScaffold].
class TentPage extends StatelessWidget {
  const TentPage({super.key, required this.child, this.top = 0});

  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => ContentWidth(
    child: Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.xl, top, AppSpacing.xl, 0),
      child: child,
    ),
  );
}

/// The large centred title under a tent, with an optional line below it.
class TentTitle extends StatelessWidget {
  const TentTitle(this.title, {super.key, this.subtitle, this.size = 36});

  final String title;
  final String? subtitle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.editorial,
              fontSize: size,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        // Room for the descenders of the Arabic title.
        if (subtitle != null) const SizedBox(height: AppSpacing.sm),
        if (subtitle != null)
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTextSize.meta,
              height: 1.6,
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
