import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/features/prayer_times/presentation/angle_smoothing.dart';

/// The Qibla compass, sewn like the app's tents: an emerald band with an ochre rim, a cream face,
/// a petal that points to the Kaaba on the band. When the phone faces the Qibla the flower on the
/// face takes its colours.
///
/// Still: north at the top. Live: the top is where the phone points, and the rose turns so its
/// north stays true. Decoration for the eyes only: the page reads the same information aloud.
///
/// Every piece is painted once and then only moved, so following the phone costs almost nothing.
class QiblaDial extends StatelessWidget {
  const QiblaDial({
    super.key,
    required this.size,
    required this.north,
    required this.marker,
    required this.live,
    required this.aligned,
    required this.labels,
  });

  final double size;

  /// Where true north is, degrees clockwise from the top.
  final double north;

  /// Where the Kaaba is, from the top; null while the reading is being disturbed: a wrong arrow is
  /// worse than none.
  final double? marker;
  final bool live;
  final bool aligned;

  /// North, east, south and west, in the interface language.
  final List<String> labels;

  /// Radii as shares of the dial's.
  static const _band = 0.83;
  static const _kaaba = 0.8;
  static const _face = 0.68;
  static const _words = 0.54;

  static Offset _at(double radius, double degrees) {
    final a = degrees * math.pi / 180;
    return Offset(math.sin(a), -math.cos(a)) * radius;
  }

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final r = size / 2;
    final rose = RepaintBoundary(
      child: CustomPaint(size: Size.square(size), painter: _RosePainter(cloth)),
    );
    final flower = AnimatedOpacity(
      opacity: aligned ? 1 : 0,
      duration: context.motion(AppMotion.medium),
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _FlowerPainter(cloth),
        ),
      ),
    );
    final needle = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _NeedlePainter(cloth, aligned: aligned),
      ),
    );
    final kaaba = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size * 0.235),
        painter: _KaabaPainter(cloth),
      ),
    );
    final marker = this.marker;
    final words = [
      for (var i = 0; i < 4; i++)
        // A word steps aside for the needle.
        if (marker == null || _apart(north + i * 90.0, marker) > 24)
          (
            i * 90.0,
            RepaintBoundary(
              child: Text(
                labels[i],
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: AppFonts.ui,
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: i == 0 ? cloth.ink : cloth.ground,
                ),
              ),
            ),
          ),
    ];
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          SmoothAngle(
            angle: north,
            builder: (context, angle) => Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(angle: angle! * math.pi / 180, child: rose),
                // The words turn with north but always read upright.
                for (final (at, word) in words)
                  Transform.translate(
                    offset: _at(r * _words, angle + at),
                    child: word,
                  ),
              ],
            ),
          ),
          flower,
          SmoothAngle(
            angle: marker,
            builder: (context, angle) => angle == null
                ? const SizedBox.shrink()
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      if (live && !aligned)
                        CustomPaint(
                          size: Size.square(size),
                          painter: _TurnPainter(
                            cloth.thread,
                            unwrapAngle(0, angle % 360),
                          ),
                        ),
                      Transform.rotate(
                        angle: angle * math.pi / 180,
                        child: needle,
                      ),
                      Transform.translate(
                        offset: _at(r * _kaaba, angle),
                        child: kaaba,
                      ),
                    ],
                  ),
          ),
          CustomPaint(
            size: Size.square(size),
            painter: _FixedPainter(cloth, live: live, aligned: aligned),
          ),
        ],
      ),
    );
  }

  static double _apart(double a, double b) =>
      (unwrapAngle(0, (a - b) % 360)).abs();
}

/// The band with its rim and marks, and the cream face with the flower chalked on it.
class _RosePainter extends CustomPainter {
  const _RosePainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    Path disc(double radius) =>
        Path()..addOval(Rect.fromCircle(center: c, radius: radius));
    canvas
      ..patch(disc(r), cloth.ochre)
      ..drawPath(disc(r - 6), Paint()..color = cloth.ground)
      ..stitches(disc(r - 10), cloth.cream.withValues(alpha: 0.55))
      ..stitches(
        disc(r * QiblaDial._face + 8),
        cloth.cream.withValues(alpha: 0.55),
      );
    // A diamond for each of the 24 winds; the four large ones are the four directions.
    for (var i = 0; i < 24; i++) {
      final a = -math.pi / 2 + i * math.pi / 12;
      final main = i % 6 == 0;
      canvas.drawPath(
        ClothCut.diamond(
          ClothCut.polar(c, r * QiblaDial._band, a),
          a,
          main ? 9 : (i.isEven ? 4.5 : 2.6),
          main ? 5.5 : (i.isEven ? 2.8 : 1.8),
        ),
        Paint()
          ..color = i == 0
              ? cloth.thread
              : main
              ? cloth.ochre
              : cloth.cream.withValues(alpha: 0.75),
      );
    }
    canvas
      ..drawPath(disc(r * QiblaDial._face + 3), Paint()..color = cloth.ochre)
      ..drawPath(disc(r * QiblaDial._face), Paint()..color = cloth.cream);
    for (var i = 0; i < 8; i++) {
      canvas.stitches(
        _petal(c, r, i),
        cloth.ground.withValues(alpha: 0.28),
        width: 1.1,
      );
    }
  }

  static Path _petal(Offset c, double r, int i) =>
      ClothCut.petal(c, i * math.pi / 4, r * 0.1, r * 0.43, r * 0.115);

  @override
  bool shouldRepaint(_RosePainter old) => old.cloth != cloth;
}

/// The same flower in colour, shown when the phone faces the Qibla.
class _FlowerPainter extends CustomPainter {
  const _FlowerPainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      canvas
        ..patch(
          ClothCut.petal(c, a, r * 0.1, r * 0.43, r * 0.115),
          i.isEven ? cloth.leaf : cloth.madder,
          edge: cloth.cream,
        )
        ..drawPath(
          ClothCut.petal(c, a, r * 0.2, r * 0.36, r * 0.045),
          Paint()..color = cloth.ochre,
        );
    }
  }

  @override
  bool shouldRepaint(_FlowerPainter old) => old.cloth != cloth;
}

/// The petal that points to the Kaaba, drawn pointing up.
class _NeedlePainter extends CustomPainter {
  const _NeedlePainter(this.cloth, {required this.aligned});

  final ClothColors cloth;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const up = -math.pi / 2;
    canvas
      ..patch(
        ClothCut.petal(c, up, 0, r * 0.7, r * 0.1),
        aligned ? cloth.ground : cloth.madder,
        edge: cloth.cream,
        edgeWidth: 2,
        stitch: cloth.cream.withValues(alpha: 0.7),
      )
      ..drawPath(
        ClothCut.petal(c, up, r * 0.22, r * 0.56, r * 0.035),
        Paint()..color = cloth.ochre,
      );
  }

  @override
  bool shouldRepaint(_NeedlePainter old) =>
      old.cloth != cloth || old.aligned != aligned;
}

/// How far is left to turn: the rim between where the phone points and the Kaaba. It shortens as
/// the phone turns.
class _TurnPainter extends CustomPainter {
  const _TurnPainter(this.color, this.degrees);

  final Color color;

  /// From the top: positive to the right.
  final double degrees;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawArc(
    (Offset.zero & size).deflate(3),
    -math.pi / 2,
    degrees * math.pi / 180,
    false,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7,
  );

  @override
  bool shouldRepaint(_TurnPainter old) =>
      old.degrees != degrees || old.color != color;
}

/// The Kaaba on a cream round, as it stands: seen from the corner of the Black Stone, so the door
/// is on the right-hand wall, close to the corner and above the ground. Black kiswa hanging in
/// folds, the gold belt in its upper third running round both walls, the embroidered curtain of
/// the door, the white roof and the marble footing.
class _KaabaPainter extends CustomPainter {
  const _KaabaPainter(this.cloth);

  final ClothColors cloth;

  static const _gold = Color(0xFFD8AC4B);
  static const _goldLight = Color(0xFFF4D98D);
  static const _goldDark = Color(0xFF8A6220);
  static const _marble = Color(0xFFEDE6D8);
  static const _marbleShade = Color(0xFFBDB3A0);

  // The two walls on a grid of 48 around the centre. Each wall runs from the near corner outward.
  static const _nearTop = Offset(0, -10.5);
  static const _nearFoot = Offset(0, 17);
  static const _leftTop = Offset(-15.5, -14);
  static const _leftFoot = Offset(-14.8, 10.5);
  static const _rightTop = Offset(15.5, -14);
  static const _rightFoot = Offset(14.8, 10.5);
  static const _farTop = Offset(0, -16.8);

  /// A point on a wall: [along] from the near corner (0) to the far one (1), [down] from the roof
  /// (0) to the ground (1).
  static Offset _on(bool right, double along, double down) {
    final top = Offset.lerp(_nearTop, right ? _rightTop : _leftTop, along)!;
    final foot = Offset.lerp(_nearFoot, right ? _rightFoot : _leftFoot, along)!;
    return Offset.lerp(top, foot, down)!;
  }

  static Path _panel(bool right, double a0, double a1, double d0, double d1) =>
      Path()..addPolygon([
        _on(right, a0, d0),
        _on(right, a1, d0),
        _on(right, a1, d1),
        _on(right, a0, d1),
      ], true);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: size.width / 2)),
        cloth.cream,
        edge: cloth.ochre,
        edgeWidth: 2.5,
      )
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(size.width / 48);
    // Its shadow on the ground.
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(-16.5, 10.5),
        Offset(0, 19.6),
        Offset(19, 12),
        Offset(15, 8),
      ], true),
      Paint()
        ..color = const Color(0x59000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
    // The roof, with the parapet's shadow along its near edges.
    final roof = Path()
      ..addPolygon(const [_nearTop, _rightTop, _farTop, _leftTop], true);
    canvas
      ..drawPath(roof, Paint()..color = _marble)
      ..drawPath(
        roof,
        Paint()
          ..color = const Color(0xFF2A2725)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.1,
      );
    _wall(canvas, right: false);
    _wall(canvas, right: true);
    _door(canvas);
    // Light catching the near corner.
    canvas
      ..drawLine(
        _nearTop,
        _on(true, 0, 0.94),
        Paint()
          ..color = const Color(0x40FFFFFF)
          ..strokeWidth = 0.5,
      )
      ..restore();
  }

  void _wall(Canvas canvas, {required bool right}) {
    final wall = _panel(right, 0, 1, 0, 0.94);
    final far = right ? _rightTop : _leftTop;
    canvas.drawPath(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: right ? Alignment.centerLeft : Alignment.centerRight,
          end: right ? Alignment.centerRight : Alignment.centerLeft,
          colors: right
              ? const [Color(0xFF34302D), Color(0xFF1D1B1A)]
              : const [Color(0xFF1B1918), Color(0xFF0C0B0B)],
        ).createShader(Rect.fromPoints(_nearFoot, far)),
    );
    // The folds of the cloth, below the belt and fainter above it.
    for (var i = 1; i < 9; i++) {
      final at = i / 9;
      canvas
        ..drawLine(
          _on(right, at, 0.37),
          _on(right, at, 0.93),
          Paint()
            ..color = Color(right ? 0x2EFFFFFF : 0x1FFFFFFF)
            ..strokeWidth = 0.35,
        )
        ..drawLine(
          _on(right, at + 0.035, 0.37),
          _on(right, at + 0.035, 0.93),
          Paint()
            ..color = const Color(0x66000000)
            ..strokeWidth = 0.45,
        );
    }
    // The belt: gold thread between two fine borders.
    final belt = _panel(right, 0, 1, 0.235, 0.345);
    canvas.drawPath(
      belt,
      Paint()..color = right ? _gold : Color.lerp(_gold, _goldDark, 0.45)!,
    );
    for (var i = 0; i < 11; i++) {
      canvas.drawPath(
        _panel(right, (i + 0.3) / 11, (i + 0.72) / 11, 0.268, 0.312),
        Paint()..color = _goldDark,
      );
    }
    final border = Paint()
      ..color = right ? _goldLight : _gold
      ..strokeWidth = 0.4;
    for (final down in const [0.225, 0.355]) {
      canvas.drawLine(_on(right, 0, down), _on(right, 1, down), border);
    }
    // The small gold squares that hang under the belt.
    for (final at in right ? const [0.72] : const [0.2, 0.5, 0.8]) {
      canvas.drawPath(
        _panel(right, at - 0.045, at + 0.045, 0.39, 0.445),
        Paint()..color = right ? _gold : _goldDark,
      );
    }
    // The marble footing.
    canvas.drawPath(
      _panel(right, 0, 1, 0.94, 1),
      Paint()..color = right ? _marble : _marbleShade,
    );
  }

  /// The door's curtain: gold all over, darker panels, a fringe at the foot.
  void _door(Canvas canvas) {
    final curtain = _panel(true, 0.16, 0.5, 0.375, 0.82);
    canvas
      ..drawPath(
        curtain,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_goldLight, _gold, _goldDark],
            stops: [0, 0.45, 1],
          ).createShader(curtain.getBounds()),
      )
      ..drawPath(
        _panel(true, 0.2, 0.46, 0.405, 0.48),
        Paint()..color = const Color(0xFF2A2420),
      )
      ..drawPath(
        _panel(true, 0.23, 0.43, 0.425, 0.46),
        Paint()..color = _goldLight,
      );
    // The two leaves of the door under it.
    for (final (from, to) in const [(0.2, 0.315), (0.345, 0.46)]) {
      canvas
        ..drawPath(
          _panel(true, from, to, 0.51, 0.785),
          Paint()..color = _goldDark,
        )
        ..drawPath(
          _panel(true, from + 0.025, to - 0.025, 0.54, 0.755),
          Paint()..color = _gold,
        );
    }
  }

  @override
  bool shouldRepaint(_KaabaPainter old) => old.cloth != cloth;
}

/// What does not turn: the star in the middle and, live, the mark for where the phone points.
class _FixedPainter extends CustomPainter {
  const _FixedPainter(this.cloth, {required this.live, required this.aligned});

  final ClothColors cloth;
  final bool live;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.1)),
        cloth.ochre,
        edge: cloth.cream,
        edgeWidth: 2,
      )
      ..drawPath(
        ClothCut.star(c, 8, r * 0.06, r * 0.042),
        Paint()..color = cloth.ink,
      );
    if (live) {
      canvas.patch(
        Path()
          ..moveTo(c.dx, 5)
          ..lineTo(c.dx - 11, -16)
          ..quadraticBezierTo(c.dx, -11, c.dx + 11, -16)
          ..close(),
        aligned ? cloth.leaf : cloth.thread,
        edge: cloth.cream,
      );
    }
  }

  @override
  bool shouldRepaint(_FixedPainter old) =>
      old.cloth != cloth || old.live != live || old.aligned != aligned;
}
