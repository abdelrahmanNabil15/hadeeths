import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/widgets/line_glyphs.dart';

/// The app's own drawing for an icon: a pen line with the soft shoulders of an ogee arch and a
/// small appliqué diamond. Used exactly like [Icon] and found like one in tests; an icon with no
/// drawing in [lineGlyphs] falls back to the Material one.
class AppIcon extends Icon {
  const AppIcon(
    super.icon, {
    super.key,
    super.size,
    super.color,
    super.semanticLabel,
    super.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final glyph = lineGlyphs[icon];
    if (icon == null || glyph == null) return super.build(context);
    final theme = IconTheme.of(context);
    final size = this.size ?? theme.size ?? 24;
    final opacity = theme.opacity ?? 1;
    var color =
        this.color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    if (opacity < 1) color = color.withValues(alpha: color.a * opacity);
    final mirrored =
        icon.matchTextDirection &&
        Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        // Like [Icon]: keeps its size, centred, where the space given is larger (a text field).
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: CustomPaint(
              size: Size.square(size),
              painter: LineGlyphPainter(
                glyph,
                color: color,
                accent: accentFor(context, color),
                mirrored: mirrored,
                shadows: shadows ?? theme.shadows ?? const [],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The diamond's colour beside a line in [color]: ochre on dark grounds, madder on light ones.
  /// Disabled icons and error icons stay in one colour.
  static Color accentFor(BuildContext context, Color color) {
    final scheme = Theme.of(context).colorScheme;
    if (color.a < 1 || color == scheme.error || color == scheme.onError) {
      return color;
    }
    return color.computeLuminance() > 0.35
        ? ClothColors.light.ochre
        : ClothColors.light.madder;
  }
}

class LineGlyphPainter extends CustomPainter {
  const LineGlyphPainter(
    this.glyph, {
    required this.color,
    required this.accent,
    this.mirrored = false,
    this.shadows = const [],
  });

  final LineGlyph glyph;
  final Color color;
  final Color accent;
  final bool mirrored;

  /// Under the lines, for an icon on a picture.
  final List<Shadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(mirrored ? size.width : 0, 0)
      ..scale((mirrored ? -1 : 1) * size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final shadow in shadows) {
      final under = shadow.toPaint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.translate(shadow.offset.dx, shadow.offset.dy);
      for (final part in [?glyph.line, ?glyph.fill]) {
        canvas.drawPath(svgPath(part), under);
      }
      canvas.restore();
    }
    final cut = glyph.cut;
    if (cut != null) {
      canvas.saveLayer(const Rect.fromLTWH(-2, -2, 28, 28), Paint());
    }
    final fill = glyph.fill;
    if (fill != null) canvas.drawPath(svgPath(fill), Paint()..color = color);
    final stroke = glyph.line;
    if (stroke != null) canvas.drawPath(svgPath(stroke), line);
    if (cut != null) {
      if (glyph.cutSolid) {
        canvas.drawPath(svgPath(cut), Paint()..blendMode = BlendMode.dstOut);
      }
      canvas
        ..drawPath(
          svgPath(cut),
          Paint()
            ..blendMode = BlendMode.dstOut
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        )
        ..restore();
    }
    for (final (x, y, r) in glyph.accents) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, y - r * 1.25),
          Offset(x + r, y),
          Offset(x, y + r * 1.25),
          Offset(x - r, y),
        ], true),
        Paint()..color = accent,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LineGlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.accent != accent ||
      old.mirrored != mirrored ||
      !listEquals(old.shadows, shadows);
}
