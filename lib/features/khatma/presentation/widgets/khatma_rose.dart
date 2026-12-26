import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// The khatma as a flower of thirty petals, one for each juz, clockwise from the top. A petal
/// takes its colour with the first page of its juz, pale at first, and fills with it from the foot
/// as the juz is read. [child] sits in the middle.
class KhatmaRose extends StatelessWidget {
  const KhatmaRose({
    super.key,
    required this.size,
    required this.juz,
    this.child,
  });

  /// With nothing read yet.
  const KhatmaRose.empty({super.key, required this.size, this.child})
    : juz = const [];

  final double size;

  /// How much of each juz is read, 0 to 1; missing ones count as unread.
  final List<double> juz;
  final Widget? child;

  static const petals = 30;

  /// How far up a petal the cloth stands: never so low that a first page cannot be seen, and full
  /// only when the juz is.
  static double fill(double share) => share <= 0
      ? 0
      : share >= 1
      ? 1
      : 0.3 + 0.6 * share;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _RosePainter(ClothColors.of(context), juz),
              ),
            ),
          ),
        ),
        if (child != null)
          SizedBox.square(
            dimension: size * 0.4,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
      ],
    ),
  );
}

class _RosePainter extends CustomPainter {
  const _RosePainter(this.cloth, this.juz);

  final ClothColors cloth;
  final List<double> juz;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final fine = r / 136; // line widths are set at the full 272
    final foot = r * 0.58, tip = r * 0.97;
    const step = 2 * math.pi / KhatmaRose.petals;
    final colors = [cloth.madder, cloth.indigo, cloth.leaf];
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, 1.5 * fine);
    for (var i = 0; i < KhatmaRose.petals; i++) {
      final angle = -math.pi / 2 + (i + 0.5) * step;
      final petal = ClothCut.petal(c, angle, foot, tip, r * 0.083);
      final share = i < juz.length ? juz[i].clamp(0.0, 1.0) : 0.0;
      canvas.drawPath(
        petal,
        Paint()..color = cloth.threadEmpty.withValues(alpha: 0.55),
      );
      if (share > 0) {
        final color = Paint()..color = colors[i % colors.length];
        if (share == 1) {
          canvas
            ..drawPath(petal, color)
            ..drawPath(
              ClothCut.petal(c, angle, r * 0.68, r * 0.87, r * 0.03),
              Paint()..color = cloth.ochre,
            );
        } else {
          canvas
            ..drawPath(
              petal,
              Paint()..color = colors[i % colors.length].withValues(alpha: 0.3),
            )
            ..save()
            ..clipPath(petal)
            ..drawCircle(c, foot + (tip - foot) * KhatmaRose.fill(share), color)
            ..restore();
        }
      }
      canvas.drawPath(
        petal,
        edge..color = share > 0 ? cloth.ochre : cloth.threadEmpty,
      );
    }
    canvas
      ..drawCircle(
        c,
        r * 0.555,
        edge
          ..strokeWidth = math.max(0.8, 2 * fine)
          ..color = cloth.ochre,
      )
      ..stitches(
        Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.52)),
        cloth.ochre,
        width: math.max(0.6, 1.2 * fine),
        dash: math.max(1.6, 4 * fine),
        gap: math.max(1.4, 3.2 * fine),
      );
  }

  @override
  bool shouldRepaint(_RosePainter old) => old.cloth != cloth || old.juz != juz;
}
