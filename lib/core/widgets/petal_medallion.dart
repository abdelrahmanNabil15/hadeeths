import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';

/// A flower with one petal for each step: the first [sewn] are coloured cloth, the rest only
/// chalked on the ground. [child] sits in its cream centre.
class PetalMedallion extends StatelessWidget {
  const PetalMedallion({
    super.key,
    required this.size,
    required this.petals,
    required this.sewn,
    required this.child,
  });

  final double size;
  final int petals;
  final int sewn;
  final Widget child;

  /// More petals than this are too thin to tell apart; longer counts are drawn to scale.
  static const _most = 30;

  /// The centre's radius as a share of the medallion's.
  static const _hub = 0.5;

  @override
  Widget build(BuildContext context) {
    final count = petals.clamp(1, _most);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _MedallionPainter(
                    cloth: ClothColors.of(context),
                    petals: count,
                    sewn: petals <= _most
                        ? sewn.clamp(0, count)
                        : (sewn / petals * count).floor(),
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
          ),
          SizedBox.square(
            // The square inside the round centre, clear of its stitches.
            dimension: size * _hub * 0.68,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ],
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  const _MedallionPainter({
    required this.cloth,
    required this.petals,
    required this.sewn,
    required this.rtl,
  });

  final ClothColors cloth;
  final int petals;
  final int sewn;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final hub = r * PetalMedallion._hub;
    final fine = r / 112; // line widths are set at the full 224
    canvas
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        cloth.ground,
        edge: cloth.ochre,
        edgeWidth: 3 * fine,
      )
      ..stitches(
        Path()..addOval(Rect.fromCircle(center: c, radius: r - 6 * fine)),
        cloth.cream.withValues(alpha: 0.5),
      );
    final step = 2 * math.pi / petals;
    final half = math.min(
      24.0 * fine,
      r * 0.72 * math.sin(math.min(step, 1) / 2) * 0.92,
    );
    // Counted from the top, in reading order.
    for (var i = petals - 1; i >= 0; i--) {
      final a = -math.pi / 2 + (rtl ? -i : i) * step;
      final petal = ClothCut.petal(
        c,
        a,
        hub * 0.9,
        r - 10 * fine,
        half,
        belly: 0.55,
      );
      if (i < sewn) {
        canvas
          ..patch(
            petal,
            i.isEven ? cloth.madder : cloth.leaf,
            edge: cloth.cream,
            edgeWidth: 1.6 * fine,
          )
          ..patch(
            ClothCut.petal(c, a, r * 0.6, r * 0.8, half * 0.36),
            cloth.ochre,
          );
      } else {
        canvas
          ..drawPath(petal, Paint()..color = cloth.groundLight)
          ..stitches(petal, cloth.cream.withValues(alpha: 0.75), width: 1.2);
      }
    }
    canvas
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: hub + 5 * fine)),
        cloth.ochre,
      )
      ..patch(
        Path()..addOval(Rect.fromCircle(center: c, radius: hub)),
        cloth.cream,
      )
      ..stitches(
        Path()..addOval(Rect.fromCircle(center: c, radius: hub - 4 * fine)),
        cloth.madder.withValues(alpha: 0.7),
        width: 1.1,
        dash: 3.6,
        gap: 2.8,
      );
  }

  @override
  bool shouldRepaint(_MedallionPainter old) =>
      old.cloth != cloth ||
      old.petals != petals ||
      old.sewn != sewn ||
      old.rtl != rtl;
}
