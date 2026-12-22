import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/widgets/line_glyphs.dart';

/// The app's illustrated icons: small pieces of khayameya, one for each section and tool.
enum ArtGlyph {
  home,
  hadith,
  mushaf,
  prayer,
  more,
  qibla,
  subha,
  adhkar,
  tracker,
  favorites,
}

/// Draws an [ArtGlyph], [size] across: in its cloth colours, or as a cut-out in [mono] when one is
/// given. Decorative: the label beside it carries the meaning.
class ArtIcon extends StatelessWidget {
  const ArtIcon(this.glyph, {super.key, this.size = 32, this.mono});

  final ArtGlyph glyph;
  final double size;
  final Color? mono;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _ArtPainter(
        glyph,
        dark: Theme.of(context).brightness == Brightness.dark,
        mono: mono,
      ),
    ),
  );
}

/// What a piece is cut from. In a cut-out, [_cut] ones are holes and the rest are the shape.
enum _Cloth {
  green(0xFF14604A, 0xFF2F7A5F),
  madder(0xFFA8322A, 0xFFC04A3C),
  indigo(0xFF24405F, 0xFF4A6F9C),
  gold(0xFFCF9A38, 0xFFDBA848),
  deep(0xFF5E1712, 0xFF5E1712),
  black(0xFF1C1B1A, 0xFF1C1B1A),

  /// Paper that stays part of the shape, and the mark on it that does not.
  page(0xFFFFF8E6, 0xFFFFF8E6),
  pageMark(0xFFA8322A, 0xFFC04A3C, cut: true),
  pageLine(0xFFC2A66B, 0xFFC2A66B, cut: true),

  ochre(0xFFDBA848, 0xFFDBA848, cut: true),
  cream(0xFFF8EDD6, 0xFFF8EDD6, cut: true),
  paper(0xFFFFF8E6, 0xFFFFF8E6, cut: true);

  const _Cloth(this.light, this.dark, {this.cut = false});

  final int light;
  final int dark;
  final bool cut;
}

/// Draws on a 48-unit grid.
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.glyph, {required this.dark, this.mono});

  final ArtGlyph glyph;
  final bool dark;
  final Color? mono;

  @override
  void paint(Canvas canvas, Size size) {
    final mono = this.mono;
    canvas
      ..save()
      ..scale(size.width / 48, size.height / 48);
    if (mono != null) {
      // Drawn solid, then faded as one, so overlapping pieces do not show through each other.
      canvas.saveLayer(
        const Rect.fromLTWH(-4, -4, 56, 56),
        Paint()..color = Color.fromRGBO(0, 0, 0, mono.a),
      );
    }
    final pen = _Pen(canvas, dark: dark, mono: mono?.withValues(alpha: 1));
    switch (glyph) {
      case ArtGlyph.home:
        _home(pen);
      case ArtGlyph.hadith:
        _hadith(pen);
      case ArtGlyph.mushaf:
        _mushaf(pen);
      case ArtGlyph.prayer:
        _prayer(pen);
      case ArtGlyph.more:
        _more(pen);
      case ArtGlyph.qibla:
        _qibla(pen);
      case ArtGlyph.subha:
        _subha(pen);
      case ArtGlyph.adhkar:
        _adhkar(pen);
      case ArtGlyph.tracker:
        _tracker(pen);
      case ArtGlyph.favorites:
        _favorites(pen);
    }
    if (mono != null) canvas.restore();
    canvas.restore();
  }

  /// A tent with its valance and an arched door.
  static void _home(_Pen p) => p
    ..fill(
      'M9 22h30v18.5a1.5 1.5 0 0 1-1.5 1.5h-27A1.5 1.5 0 0 1 9 40.5z',
      _Cloth.green,
    )
    ..shade('M24 22h15v18.5a1.5 1.5 0 0 1-1.5 1.5H24z')
    ..fill(
      'M24 5L44 21.5a1.6 1.6 0 0 1-1 2.8H5a1.6 1.6 0 0 1-1-2.8z',
      _Cloth.madder,
    )
    ..shade('M24 5L44 21.5a1.6 1.6 0 0 1-1 2.8H24z')
    ..stitch('M10 21.6L24 9.8L38 21.6', _Cloth.cream)
    ..diamond(24, 17.6, 2.6, 3.3, _Cloth.ochre)
    ..fill('M3.5 23.2h41v2.8h-41z', _Cloth.gold)
    ..fill(
      'M17.5 42V34.5c0-3.3 3.3-4.6 6.5-7 3.2 2.4 6.5 3.7 6.5 7V42z',
      _Cloth.ochre,
    )
    ..fill('M20 42v-7c0-2 2-3 4-4.6 2 1.6 4 2.6 4 4.6v7z', _Cloth.deep)
    ..diamond(13.2, 34, 1.7, 2.5, _Cloth.ochre)
    ..diamond(34.8, 34, 1.7, 2.5, _Cloth.ochre);

  /// A bound book with a tooled cover.
  static void _hadith(_Pen p) => p
    ..fill('M12 39.5h27V44H13.5A3.5 3.5 0 0 1 10 40.5z', _Cloth.gold)
    ..fill('M13 40h25v2.7H13.5a1.4 1.4 0 0 1-1.4-1.4z', _Cloth.paper)
    ..fill(
      'M13.5 4H37a2 2 0 0 1 2 2v34H13.5a3.5 3.5 0 0 0-3.5 1V7.5A3.5 3.5 0 0 1 13.5 4z',
      _Cloth.madder,
    )
    ..shade('M10 7.5A3.5 3.5 0 0 1 13.5 4H15v36h-1.5a3.5 3.5 0 0 0-3.5 1z')
    ..line('M18 7.5h18v29H18z', _Cloth.ochre, 1.5)
    ..fill(
      'M18 7.5h5.5L18 13zM36 7.5h-5.5L36 13zM18 36.5h5.5L18 31zM36 36.5h-5.5L36 31z',
      _Cloth.ochre,
    )
    ..star(27, 22, 6.6, _Cloth.ochre)
    ..star(27, 22, 4.2, _Cloth.green)
    ..dot(27, 22, 1.5, _Cloth.cream);

  /// An open mushaf on its stand.
  static void _mushaf(_Pen p) {
    p
      ..line('M10 44.5L31 31.5M38 44.5L17 31.5', _Cloth.gold, 3.6)
      ..fill(
        'M24 12C18.5 7.5 11 7 3.5 8.5v23C11 30 18.5 31 24 35.5 29.5 31 37 30 44.5 31.5v-23'
        'C37 7 29.5 7.5 24 12z',
        _Cloth.green,
      )
      ..fill(
        'M24 10.5C19 6.5 13 5.5 6 6.5v21.5c7-1 13 .2 18 4.2 5-4 11-5.2 18-4.2V6.5'
        'c-7-1-13 0-18 4z',
        _Cloth.page,
      )
      ..shade('M24 10.5c5-4 11-5 18-4v21.5c-7-1-13 .2-18 4.2z', opacity: 0.08)
      ..line('M24 11v20.5', _Cloth.pageLine, 1.3);
    for (final y in const [17.3, 21.6]) {
      p.line(
        'M9.5 ${y}c4-.2 7.5 .6 11 2.6M38.5 ${y}c-4-.2-7.5 .6-11 2.6',
        _Cloth.pageLine,
        1.3,
      );
    }
    p
      ..star(15, 12.3, 2.7, _Cloth.pageMark)
      ..star(33, 12.3, 2.7, _Cloth.pageMark);
  }

  /// A mosque: a ribbed dome, a crescent and a minaret.
  static void _prayer(_Pen p) => p
    ..fill('M7 26h24v16H7z', _Cloth.green)
    ..shade('M19 26h12v16H19z')
    ..fill('M8 26c-1.5-7 5-9.5 11-16 6 6.5 12.5 9 11 16z', _Cloth.madder)
    ..shade('M19 10c6 6.5 12.5 9 11 16H19z')
    ..stitch('M12 23.5c0-4 3.5-6 7-9.5 3.5 3.5 7 5.5 7 9.5', _Cloth.cream)
    ..fill('M5.5 25.5h27v2.8h-27z', _Cloth.gold)
    ..line('M19 10V7.8', _Cloth.gold, 1.5)
    ..fill(
      'M20.5 2.3a3.1 3.1 0 1 0 1.2 4.7 2.7 2.7 0 1 1-1.2-4.7z',
      _Cloth.gold,
    )
    ..fill('M13.5 42v-5.5c0-3 2.8-4 5.5-6 2.7 2 5.5 3 5.5 6V42z', _Cloth.ochre)
    ..fill(
      'M15.8 42v-5c0-1.9 1.6-2.6 3.2-3.8 1.6 1.2 3.2 1.9 3.2 3.8v5z',
      _Cloth.deep,
    )
    ..fill('M35 17h7v25h-7z', _Cloth.indigo)
    ..shade('M38.5 17H42v25h-3.5z')
    ..fill('M35.5 12.5c0-2.5 1.7-3.5 3-6 1.3 2.5 3 3.5 3 6z', _Cloth.madder)
    ..fill('M36 12h5v4h-5z', _Cloth.paper)
    ..fill('M33.7 15.3h9.6v2.4h-9.6z', _Cloth.gold)
    ..fill('M34.5 27h8v2h-8z', _Cloth.gold)
    ..diamond(38.5, 22.3, 1.4, 2.4, _Cloth.ochre)
    ..diamond(38.5, 34.5, 1.4, 2.8, _Cloth.ochre)
    ..fill('M4 41h40v2.8H4z', _Cloth.gold);

  /// The eight-petal flower of the tents.
  static void _more(_Pen p) {
    for (var i = 0; i < 8; i++) {
      p.turned(i * math.pi / 4, () {
        p
          ..fill(
            'M24 21.5C18.5 15.5 19 9.5 24 2.5 29 9.5 29.5 15.5 24 21.5z',
            i.isEven ? _Cloth.madder : _Cloth.green,
          )
          ..fill('M24 17c-2.2-3-2-5.5 0-8.5 2 3 2.2 5.5 0 8.5z', _Cloth.ochre);
      });
    }
    p
      ..star(24, 24, 7.6, _Cloth.gold)
      ..star(24, 24, 5.2, _Cloth.paper)
      ..dot(24, 24, 2, _Cloth.madder);
  }

  /// The Qibla dial with the Kaaba in the middle.
  static void _qibla(_Pen p) {
    p
      ..dot(24, 25, 19, _Cloth.gold)
      ..dot(24, 25, 17, _Cloth.green);
    for (var i = 0; i < 16; i++) {
      final a = math.pi * i / 8;
      p.diamond(
        24 + 14.7 * math.cos(a),
        25 + 14.7 * math.sin(a),
        1.1,
        1.1,
        _Cloth.ochre,
      );
    }
    p
      ..dot(24, 25, 12, _Cloth.paper)
      ..fill('M24 1.5l5.5 9H18.5z', _Cloth.madder)
      ..shade('M24 1.5l5.5 9H24z')
      ..fill('M16 19.3L24 16.8l8 2.5v11L24 34.5 16 30.3z', _Cloth.black)
      ..fill('M18.6 19.4L24 17.9l5.4 1.5L24 21.3z', _Cloth.paper)
      ..light('M24 21.9l8-2.6v11L24 34.5z')
      ..line('M16.2 23.4L24 26.3l7.8-2.9', _Cloth.ochre, 1.7)
      ..fill('M25.6 28.2l3-1.15v4.5l-3 1.5z', _Cloth.ochre);
  }

  /// Prayer beads with their tassel.
  static void _subha(_Pen p) {
    p.ring(24, 18.5, 14.5, _Cloth.gold, 1);
    for (var i = 1; i < 16; i++) {
      final a = math.pi * i / 8 + math.pi / 2;
      final x = 24 + 14.5 * math.cos(a), y = 18.5 + 14.5 * math.sin(a);
      final large = i % 4 == 0;
      p
        ..dot(x, y, large ? 3.1 : 2.55, large ? _Cloth.gold : _Cloth.madder)
        ..gleam(x - 0.8, y - 0.8, 0.75);
    }
    p
      ..fill(
        'M24 29.5c2 0 3 1.5 3 3.3C27 34.6 25.5 36.5 24 37.5c-1.5-1-3-2.9-3-4.7'
        'c0-1.8 1-3.3 3-3.3z',
        _Cloth.gold,
      )
      ..fill('M22 37h4l2.3 9h-8.6z', _Cloth.green)
      ..line('M22.6 41l-.6 4.5M25.4 41l.6 4.5', _Cloth.cream, 0.8)
      ..fill('M21.7 36.6h4.6v2.2h-4.6z', _Cloth.madder)
      ..star(24, 18.5, 5.5, _Cloth.green)
      ..star(24, 18.5, 3.2, _Cloth.ochre);
  }

  /// Morning and evening: the sun on the horizon under the crescent.
  static void _adhkar(_Pen p) {
    p
      ..dot(24, 24, 20, _Cloth.gold)
      ..dot(24, 24, 18, _Cloth.indigo)
      ..fill('M14.5 31a9.5 9.5 0 0 1 19 0z', _Cloth.ochre)
      ..fill('M7.4 31h33.2a18 18 0 0 1-33.2 0z', _Cloth.green)
      ..stitch('M12 35.3h24', _Cloth.cream)
      ..fill(
        'M26 7.8a5.2 5.2 0 1 0 3.4 7.7 4.2 4.2 0 1 1-3.4-7.7z',
        _Cloth.cream,
      );
    for (final degrees in const [-160.0, -133.0, -47.0, -20.0]) {
      final a = degrees * math.pi / 180;
      p.diamond(
        24 + 13.5 * math.cos(a),
        31 + 13.5 * math.sin(a),
        1.4,
        2,
        _Cloth.cream,
      );
    }
  }

  /// A calendar page with the day marked done.
  static void _tracker(_Pen p) => p
    ..fill(
      'M9 8h30a3 3 0 0 1 3 3v29a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3V11a3 3 0 0 1 3-3z',
      _Cloth.green,
    )
    ..stitch('M10 15.2h28', _Cloth.cream)
    ..fill('M9.5 19h29v19.5h-29z', _Cloth.paper)
    ..line('M15 5v6.5M33 5v6.5', _Cloth.gold, 3)
    ..line('M15.5 29Q20.5 31 22.7 34.8 26 27 33 22.8', _Cloth.madder, 3.6);

  /// A bookmark ribbon with a star.
  static void _favorites(_Pen p) => p
    ..fill(
      'M11.5 44.5V15c0-6 6.5-7.5 12.5-12 6 4.5 12.5 6 12.5 12v29.5L24 36.5z',
      _Cloth.madder,
    )
    ..shade('M24 3c6 4.5 12.5 6 12.5 12v29.5L24 36.5z')
    ..stitch(
      'M14.3 39.3V15.5c0-4.3 5-5.7 9.7-9.1 4.7 3.4 9.7 4.8 9.7 9.1v23.8',
      _Cloth.cream,
    )
    ..star(24, 20.5, 7.4, _Cloth.ochre)
    ..star(24, 20.5, 4.6, _Cloth.green)
    ..dot(24, 20.5, 1.6, _Cloth.cream);

  @override
  bool shouldRepaint(_ArtPainter old) =>
      old.glyph != glyph || old.dark != dark || old.mono != mono;
}

/// Lays the pieces: in colour, or as one shape with holes.
class _Pen {
  _Pen(this.canvas, {required this.dark, required this.mono});

  final Canvas canvas;
  final bool dark;

  /// Opaque; null for colour.
  final Color? mono;

  Paint _paint(_Cloth cloth) {
    final mono = this.mono;
    if (mono == null) {
      return Paint()..color = Color(dark ? cloth.dark : cloth.light);
    }
    return cloth.cut
        ? (Paint()..blendMode = BlendMode.dstOut)
        : (Paint()..color = mono);
  }

  void fill(String d, _Cloth cloth) =>
      canvas.drawPath(svgPath(d), _paint(cloth));

  void line(String d, _Cloth cloth, double width) => canvas.drawPath(
    svgPath(d),
    _paint(cloth)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  void dot(double x, double y, double r, _Cloth cloth) =>
      canvas.drawCircle(Offset(x, y), r, _paint(cloth));

  void ring(double x, double y, double r, _Cloth cloth, double width) =>
      canvas.drawCircle(
        Offset(x, y),
        r,
        _paint(cloth)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );

  void diamond(double x, double y, double w, double h, _Cloth cloth) =>
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, y - h),
          Offset(x + w, y),
          Offset(x, y + h),
          Offset(x - w, y),
        ], true),
        _paint(cloth),
      );

  /// The eight-pointed star.
  void star(double x, double y, double r, _Cloth cloth) => canvas.drawPath(
    Path()..addPolygon([
      for (var i = 0; i < 16; i++)
        Offset(x, y) +
            Offset.fromDirection(
              math.pi * i / 8 - math.pi / 2,
              i.isEven ? r : r * 0.77,
            ),
    ], true),
    _paint(cloth),
  );

  /// Running stitches.
  void stitch(String d, _Cloth cloth) {
    final paint = _paint(cloth)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (final metric in svgPath(d).computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 3.4) {
        canvas.drawPath(metric.extractPath(at, at + 1.9), paint);
      }
    }
  }

  /// The side away from the light. Colour only, like [light] and [gleam].
  void shade(String d, {double opacity = 0.13}) {
    if (mono != null) return;
    canvas.drawPath(
      svgPath(d),
      Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }

  void light(String d) {
    if (mono != null) return;
    canvas.drawPath(svgPath(d), Paint()..color = const Color(0x21FFFFFF));
  }

  void gleam(double x, double y, double r) {
    if (mono != null) return;
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = const Color(0x73FFFFFF),
    );
  }

  void turned(double angle, VoidCallback draw) {
    canvas
      ..save()
      ..translate(24, 24)
      ..rotate(angle)
      ..translate(-24, -24);
    draw();
    canvas.restore();
  }
}
