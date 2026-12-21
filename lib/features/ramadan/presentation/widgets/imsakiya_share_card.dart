import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_labels.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_table.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The shared picture: 360 x 450, rendered at a pixel ratio of 3 for 1080 x 1350.
const imsakiyaShareSize = Size(360, 450);

const _goldLight = Color(0xFFFFE9A6);
const _goldDeep = Color(0xFFD9A441);

/// The month in two columns on a night-to-emerald card. It always uses the light palette and
/// ignores the text size setting, so the picture looks the same for everyone.
///
/// Hierarchy, top to bottom: the title, the year, the place and months, the two tables, the
/// disclaimer and the signature.
class ImsakiyaShareCard extends StatelessWidget {
  const ImsakiyaShareCard({
    super.key,
    required this.table,
    required this.placeName,
  });

  final Imsakiya table;
  final String? placeName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const colors = AppColors.light;
    final half = (table.rows.length / 2).ceil();
    final first = table.rows.sublist(0, half);
    final second = table.rows.sublist(half);
    final where = [?placeName, imsakiyaMonths(l10n, table)].join(' · ');
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Theme(
        data: ThemeData(
          brightness: Brightness.light,
          fontFamily: AppFonts.ui,
          colorScheme: ColorScheme.fromSeed(seedColor: colors.hero),
          extensions: const [AppColors.light],
        ),
        child: SizedBox.fromSize(
          size: imsakiyaShareSize,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0F1A40),
                  Color(0xFF0D3350),
                  Color(0xFF0B4A3E),
                  Color(0xFF06241F),
                ],
                stops: [0, 0.34, 0.7, 1],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GeometricPattern(
                    color: colors.onHero.withValues(alpha: 0.035),
                    tileSize: 56,
                  ),
                ),
                const Positioned.fill(
                  child: CustomPaint(painter: _SkyPainter()),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.nightlight_round,
                        size: 14,
                        color: _goldLight,
                      ),
                      ShaderMask(
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_goldLight, _goldDeep],
                        ).createShader(rect),
                        blendMode: BlendMode.srcIn,
                        child: Text(
                          l10n.imsakiyaTitle,
                          style: const TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: 34,
                            height: 1.05,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const _Ornament(),
                      const SizedBox(height: 3),
                      Text(
                        l10n.imsakiyaHeading('${table.season.hijriYear}'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        where,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: colors.onHeroMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: imsakiyaShareSize.width - 28,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ImsakiyaTable(
                                    rows: first,
                                    compact: true,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ImsakiyaTable(
                                    rows: second,
                                    compact: true,
                                    padRows: first.length - second.length,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.nightlight_round,
                            size: 12,
                            color: _goldDeep,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.appName,
                            style: const TextStyle(
                              fontFamily: AppFonts.editorial,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _goldDeep,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                l10n.imsakiyaFooter,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onHeroMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin gold rule with a small diamond in the middle, under the title.
class _Ornament extends StatelessWidget {
  const _Ornament();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 120,
    height: 8,
    child: CustomPaint(painter: _OrnamentPainter()),
  );
}

class _OrnamentPainter extends CustomPainter {
  const _OrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final c = size.width / 2;
    final line = Paint()
      ..strokeWidth = 0.8
      ..shader = const LinearGradient(
        colors: [Color(0x00D9A441), _goldDeep, Color(0x00D9A441)],
      ).createShader(Offset.zero & size);
    canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    final diamond = Path()
      ..moveTo(c, y - 3.5)
      ..lineTo(c + 3.5, y)
      ..lineTo(c, y + 3.5)
      ..lineTo(c - 3.5, y)
      ..close();
    canvas.drawPath(diamond, Paint()..color = _goldLight);
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) => false;
}

/// The night behind the card: a soft warm glow under the title, a few stars and two pairs of
/// lanterns hanging from the top corners. Drawn, deterministic, no images.
class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final glowCentre = Offset(size.width / 2, 40);
    canvas.drawCircle(
      glowCentre,
      130,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _goldDeep.withValues(alpha: 0.2),
            _goldDeep.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCentre, radius: 130)),
    );
    // A few stars in the top band, clear of the title.
    var seed = 11;
    double next() {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed / 0x7fffffff;
    }

    final star = Paint();
    for (var i = 0; i < 26; i++) {
      final x = next() * size.width;
      final y = next() * 105;
      final r = 0.5 + next() * 0.9;
      if (x > 90 && x < size.width - 90 && y > 30) continue;
      star.color = Colors.white.withValues(alpha: 0.2 + next() * 0.45);
      canvas.drawCircle(Offset(x, y), r, star);
    }
    // Mirrored pairs: a tall lantern and a short one on each side.
    _lantern(canvas, const Offset(28, 0), 40, 11);
    _lantern(canvas, const Offset(58, 0), 18, 7);
    _lantern(canvas, Offset(size.width - 28, 0), 40, 11);
    _lantern(canvas, Offset(size.width - 58, 0), 18, 7);
  }

  /// A lantern on a string [drop] long from [top], [half] wide at its widest on each side.
  void _lantern(Canvas canvas, Offset top, double drop, double half) {
    final cx = top.dx;
    final y0 = top.dy + drop;
    final h = half * 2.7;
    canvas.drawLine(
      top,
      Offset(cx, y0 - 5),
      Paint()
        ..color = _goldDeep.withValues(alpha: 0.75)
        ..strokeWidth = 0.9,
    );
    final centre = Offset(cx, y0 + h / 2);
    canvas.drawCircle(
      centre,
      half * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _goldLight.withValues(alpha: 0.3),
            _goldLight.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: half * 2.4)),
    );
    // Finial ring, cap, ogee body and a small base.
    canvas.drawCircle(
      Offset(cx, y0 - 4),
      1.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = _goldDeep,
    );
    final cap = Path()
      ..moveTo(cx - half * 0.45, y0)
      ..lineTo(cx, y0 - 3.5)
      ..lineTo(cx + half * 0.45, y0)
      ..close();
    final cap2 = Paint()..color = const Color(0xFFB9791B);
    canvas.drawPath(cap, cap2);
    final body = Path()
      ..moveTo(cx - half * 0.45, y0)
      ..lineTo(cx + half * 0.45, y0)
      ..cubicTo(
        cx + half * 1.15,
        y0 + h * 0.25,
        cx + half * 1.1,
        y0 + h * 0.6,
        cx + half * 0.45,
        y0 + h * 0.9,
      )
      ..lineTo(cx - half * 0.45, y0 + h * 0.9)
      ..cubicTo(
        cx - half * 1.1,
        y0 + h * 0.6,
        cx - half * 1.15,
        y0 + h * 0.25,
        cx - half * 0.45,
        y0,
      )
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_goldLight, _goldDeep],
        ).createShader(Rect.fromLTWH(cx - half, y0, half * 2, h)),
    );
    final rib = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xFF7A4A08).withValues(alpha: 0.55);
    canvas.drawPath(body, rib);
    canvas.drawLine(Offset(cx, y0), Offset(cx, y0 + h * 0.9), rib);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - half * 0.5, y0 + h * 0.9, half, 3),
        const Radius.circular(1),
      ),
      cap2,
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) => false;
}
