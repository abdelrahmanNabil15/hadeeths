import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

/// A reciter's own colours and rosette, so each is known at a glance. There are no portraits: the
/// source gives none.
class ReciterLook {
  const ReciterLook._(this.light, this.deep, this.folds);

  final Color light;
  final Color deep;

  /// How many points the rosette has.
  final int folds;

  static const _all = [
    ReciterLook._(Color(0xFF2F5F9E), Color(0xFF10264C), 12),
    ReciterLook._(Color(0xFF96394A), Color(0xFF3F1019), 8),
    ReciterLook._(Color(0xFF6F4A93), Color(0xFF2A1740), 10),
    ReciterLook._(Color(0xFF1F7484), Color(0xFF082F3A), 16),
    ReciterLook._(Color(0xFFA0683A), Color(0xFF42240F), 12),
    ReciterLook._(Color(0xFF45548F), Color(0xFF181E40), 8),
    ReciterLook._(Color(0xFFA5503B), Color(0xFF451A10), 10),
    ReciterLook._(Color(0xFF4D6675), Color(0xFF1A2830), 16),
    ReciterLook._(Color(0xFF8C4270), Color(0xFF381329), 12),
    ReciterLook._(Color(0xFF85752F), Color(0xFF352D0E), 8),
    ReciterLook._(Color(0xFF7A5148), Color(0xFF2E1A15), 16),
  ];

  static ReciterLook at(int place) => _all[place % _all.length];
}

/// One reciter, with every way of reciting the source has from them.
class ReciterVoice {
  ReciterVoice(this.look);

  final ReciterLook look;
  final recordings = <Reciter>[];

  String get name => recordings.first.name;

  /// Whether to show them among the first.
  bool get wellKnown => recordings.any(
    (r) => SuraRecitations.of(r.id)?.wellKnown ?? !SuraRecitations.has(r.id),
  );

  /// How many suras the fullest of the recordings has.
  int get suras => recordings
      .map((r) => RecitationSizes.suras - SuraRecitations.missing(r.id).length)
      .reduce(math.max);

  static List<ReciterVoice> of(List<Reciter> reciters) {
    final voices = <String, ReciterVoice>{};
    for (final reciter in reciters) {
      voices
          .putIfAbsent(
            ReciterNames.latin(reciter.name),
            () => ReciterVoice(ReciterLook.at(voices.length)),
          )
          .recordings
          .add(reciter);
    }
    return voices.values.toList();
  }
}

const _bright = Color(0xFFFBEBC2);
const _gold = Color(0xFFDDB768);
const _shade = Color(0xFFA9792F);

const _nameShadow = [
  Shadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 2)),
];

/// The card of a reciter: their rosette in a gilded arch, and their name in both languages.
class ReciterCard extends StatelessWidget {
  const ReciterCard({
    super.key,
    required this.name,
    required this.first,
    required this.second,
    required this.look,
  });

  /// As the source gives it.
  final String name;
  final String first;
  final String? second;
  final ReciterLook look;

  static const aspectRatio = _field / _tall;
  static const _field = 360.0;
  static const _tall = 470.0;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CardFrame(painter: _ArchPainter(look), radius: 30),
      // The words are part of the picture; the page has them again as text that grows.
      FittedBox(
        child: SizedBox(
          width: _field,
          height: _tall,
          child: MediaQuery.withNoTextScaling(
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: Rect.fromCircle(center: _heart, radius: 40),
                  child: Center(
                    child: _Letter(name: name, look: look, size: 46),
                  ),
                ),
                Positioned(
                  left: 40,
                  right: 40,
                  top: 336,
                  height: 92,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          first,
                          style: const TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: 34,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFFFBF2),
                            shadows: _nameShadow,
                          ),
                        ),
                        if (second case final second?)
                          Text(
                            second,
                            style: const TextStyle(
                              fontFamily: AppFonts.ui,
                              fontSize: 15,
                              height: 1.6,
                              fontWeight: FontWeight.w600,
                              color: _bright,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

const _heart = Offset(180, 196);

class _Letter extends StatelessWidget {
  const _Letter({required this.name, required this.look, required this.size});

  final String name;
  final ReciterLook look;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    ReciterNames.initial(name),
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      fontFamily: AppFonts.editorial,
      fontSize: size,
      height: 1,
      fontWeight: FontWeight.w700,
      color: look.deep,
    ),
  );
}

/// A reciter's rosette on its own, round, for a list.
class ReciterRosette extends StatelessWidget {
  const ReciterRosette({
    super.key,
    required this.name,
    required this.look,
    required this.size,
  });

  final String name;
  final ReciterLook look;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: look.deep.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: RepaintBoundary(
          child: StillPaint(
            painter: _RosettePainter(look),
            child: Center(
              child: _Letter(name: name, look: look, size: size * 0.2),
            ),
          ),
        ),
      ),
    ),
  );
}

Shader _metal(Rect box) => const LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_bright, _gold, _shade, _gold, _bright],
  stops: [0, 0.3, 0.55, 0.8, 1],
).createShader(box);

void _rosette(Canvas canvas, Offset center, double r, ReciterLook look) {
  final n = look.folds;
  final box = Rect.fromCircle(center: center, radius: r);
  final metal = _metal(box);
  Offset at(double turn, double radius) =>
      center +
      Offset.fromDirection(turn * 2 * math.pi / n - math.pi / 2, radius);
  Paint line(double width, [double alpha = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..strokeWidth = r * width
    ..color = Colors.black.withValues(alpha: alpha)
    ..shader = metal;

  // The star whose lines cross behind the petals.
  Path star(int skip, double radius, double turn) {
    final path = Path();
    for (var i = 0; i < n; i++) {
      final from = at(i + turn, radius);
      final to = at(i + skip + turn, radius);
      path
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
    }
    return path;
  }

  Path petal(double turn, double inner, double outer, double wide) {
    final a = at(turn, inner);
    final b = at(turn, outer);
    final middle = inner + (outer - inner) * 0.55;
    final left = at(turn - wide, middle);
    final right = at(turn + wide, middle);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(left.dx, left.dy, b.dx, b.dy)
      ..quadraticBezierTo(right.dx, right.dy, a.dx, a.dy)
      ..close();
  }

  canvas
    ..drawPath(star((n * 3 / 8).round(), r * 0.97, 0), line(0.008, 0.5))
    ..drawPath(star((n * 3 / 8).round(), r * 0.97, 0.5), line(0.006, 0.3))
    ..drawCircle(center, r * 0.985, line(0.016))
    ..drawCircle(center, r * 0.945, line(0.006, 0.7));
  for (var i = 0; i < n; i++) {
    final behind = petal(i + 0.5, r * 0.3, r * 0.93, 0.62);
    canvas
      ..drawPath(behind, Paint()..color = look.deep.withValues(alpha: 0.45))
      ..drawPath(behind, line(0.009, 0.8));
  }
  for (var i = 0; i < n; i++) {
    final front = petal(i.toDouble(), r * 0.3, r * 0.76, 0.56);
    canvas
      ..drawPath(front, Paint()..color = look.light)
      ..drawPath(
        front,
        Paint()
          ..shader = RadialGradient(
            colors: [_gold.withValues(alpha: 0.75), _gold.withValues(alpha: 0)],
            stops: const [0.35, 0.8],
          ).createShader(box),
      )
      ..drawPath(front, line(0.013))
      ..drawCircle(
        at(i.toDouble(), r * 0.86),
        r * 0.022,
        Paint()..shader = metal,
      );
  }
  canvas
    ..drawCircle(
      center,
      r * 0.36,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.04),
    )
    ..drawCircle(
      center,
      r * 0.34,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.1,
          colors: [Color(0xFFFFF8E4), Color(0xFFEFD493), Color(0xFFC99A48)],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.34)),
    )
    ..drawCircle(
      center,
      r * 0.29,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.008
        ..color = look.deep.withValues(alpha: 0.5),
    );
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter(this.look);

  final ReciterLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawCircle(
      box.center,
      size.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [look.light, look.deep],
        ).createShader(box),
    );
    _rosette(canvas, box.center, size.width * 0.47, look);
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.look != look;
}

class _ArchPainter extends CustomPainter {
  const _ArchPainter(this.look);

  final ReciterLook look;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(
      size.width / ReciterCard._field,
      size.height / ReciterCard._tall,
    );
    const box = Rect.fromLTWH(0, 0, ReciterCard._field, ReciterCard._tall);
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(look.light, look.deep, 0.55)!, look.deep],
        ).createShader(box),
    );
    _lattice(canvas, box);

    // The arch, and the light within it.
    final arch = _arch(22);
    canvas
      ..drawPath(
        arch,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.95,
            colors: [
              Color.lerp(look.light, Colors.white, 0.2)!,
              look.light,
              look.deep,
            ],
            stops: const [0, 0.35, 1],
          ).createShader(box),
      )
      ..drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..shader = _metal(box),
      )
      ..drawPath(
        _arch(30),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = _gold.withValues(alpha: 0.7),
      );
    _rosette(canvas, _heart, 126, look);

    // A sheen across the whole, as on enamel.
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.05),
          ],
          stops: const [0, 0.42, 1],
        ).createShader(box),
    );
  }

  static Path _arch(double inset) {
    const w = ReciterCard._field;
    const h = ReciterCard._tall;
    final spring = 150 + inset * 0.2;
    return Path()
      ..moveTo(inset, h - inset - 14)
      ..lineTo(inset, spring)
      ..cubicTo(inset, 78, w * 0.36, 62, w / 2, inset)
      ..cubicTo(w * 0.64, 62, w - inset, 78, w - inset, spring)
      ..lineTo(w - inset, h - inset - 14)
      ..quadraticBezierTo(w - inset, h - inset, w - inset - 14, h - inset)
      ..lineTo(inset + 14, h - inset)
      ..quadraticBezierTo(inset, h - inset, inset, h - inset - 14)
      ..close();
  }

  static void _lattice(Canvas canvas, Rect box) {
    const tile = 30.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = _gold.withValues(alpha: 0.35);
    for (var y = 0.0; y <= box.height; y += tile) {
      for (var x = 0.0; x <= box.width; x += tile) {
        final square = Rect.fromCircle(
          center: Offset(x, y),
          radius: tile * 0.3,
        );
        canvas
          ..drawRect(square, paint)
          ..save()
          ..translate(x, y)
          ..rotate(math.pi / 4)
          ..translate(-x, -y)
          ..drawRect(square, paint)
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.look != look;
}
