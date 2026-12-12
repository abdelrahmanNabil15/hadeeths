import 'package:flutter/widgets.dart';

/// The app's own line drawings for its tools, after the design, so the same tool looks the same
/// wherever it is offered (Home, More).
enum ToolGlyph { subha, qibla, adhkar, tracker, favorites }

/// Draws a [ToolGlyph] as a thin line drawing, [size] across, in [color]. Decorative: the tool's
/// name carries its meaning.
class ToolGlyphIcon extends StatelessWidget {
  const ToolGlyphIcon(
    this.glyph, {
    super.key,
    required this.color,
    this.size = 24,
  });

  final ToolGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, color),
    ),
  );
}

/// Draws on a 24-unit grid, scaled to the size given.
class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final ToolGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case ToolGlyph.subha:
        // A loop of beads with the tassel at its foot.
        for (final (x, y) in const [
          (12.0, 4.0),
          (18.0, 7.0),
          (20.0, 13.0),
          (17.0, 19.0),
          (6.0, 7.0),
          (4.0, 13.0),
          (7.0, 19.0),
        ]) {
          canvas.drawCircle(Offset(x, y), 1.6, line);
        }
        canvas.drawLine(const Offset(12, 19), const Offset(12, 22.5), line);
        canvas.drawCircle(const Offset(12, 19), 0.9, Paint()..color = color);
      case ToolGlyph.qibla:
        // A compass with its needle.
        canvas.drawCircle(const Offset(12, 12), 9, line);
        canvas.drawPath(
          Path()
            ..moveTo(12, 6)
            ..lineTo(15, 13)
            ..lineTo(12, 11.5)
            ..lineTo(9, 13)
            ..close(),
          line,
        );
      case ToolGlyph.adhkar:
        // A crescent.
        canvas.drawPath(
          Path()
            ..moveTo(20, 14)
            ..arcToPoint(
              const Offset(10, 4),
              radius: const Radius.circular(8),
              largeArc: true,
            )
            ..arcToPoint(
              const Offset(20, 14),
              radius: const Radius.circular(6),
              clockwise: false,
            )
            ..close(),
          line,
        );
      case ToolGlyph.tracker:
        // A calendar page.
        canvas.drawRRect(
          RRect.fromLTRBR(3, 5, 21, 21, const Radius.circular(2)),
          line,
        );
        canvas.drawLine(const Offset(3, 10), const Offset(21, 10), line);
        canvas.drawLine(const Offset(8, 3), const Offset(8, 7), line);
        canvas.drawLine(const Offset(16, 3), const Offset(16, 7), line);
      case ToolGlyph.favorites:
        // A bookmark ribbon.
        canvas.drawPath(
          Path()
            ..moveTo(6, 3)
            ..lineTo(18, 3)
            ..lineTo(18, 21)
            ..lineTo(12, 16.5)
            ..lineTo(6, 21)
            ..close(),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
