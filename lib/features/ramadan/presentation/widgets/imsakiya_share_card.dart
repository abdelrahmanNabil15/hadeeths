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

/// The month in two columns on the emerald card. It always uses the light palette and ignores the
/// text size setting, so the picture looks the same for everyone.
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
    final subtitle = [
      l10n.imsakiyaHeading('${table.season.hijriYear}'),
      ?placeName,
      imsakiyaMonths(l10n, table),
    ].join(' · ');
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
                  Color(0xFF111B45),
                  Color(0xFF0E3B52),
                  Color(0xFF0B4A3E),
                  Color(0xFF06241F),
                ],
                stops: [0, 0.38, 0.72, 1],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GeometricPattern(
                    color: colors.onHero.withValues(alpha: 0.045),
                    tileSize: 56,
                  ),
                ),
                const Positioned.fill(
                  child: CustomPaint(painter: _SkyPainter()),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  child: Column(
                    children: [
                      Icon(
                        Icons.nightlight_round,
                        size: 20,
                        color: const Color(0xFFFFE9A6),
                      ),
                      const SizedBox(height: 2),
                      ShaderMask(
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFF0B8), Color(0xFFE2B24E)],
                        ).createShader(rect),
                        blendMode: BlendMode.srcIn,
                        child: Text(
                          l10n.imsakiyaTitle,
                          style: const TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: 34,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: colors.onHero,
                        ),
                      ),
                      const SizedBox(height: 10),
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
                          Icon(
                            Icons.nightlight_round,
                            size: 12,
                            color: colors.heroAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.appName,
                            style: TextStyle(
                              fontFamily: AppFonts.editorial,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: colors.heroAccent,
                            ),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              l10n.imsakiyaFooter,
                              style: TextStyle(
                                fontSize: 8.5,
                                color: colors.onHeroMuted,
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

/// The night behind the card: a warm glow under the title, scattered stars and two lanterns
/// hanging from the top corners. Drawn, deterministic, no images.
class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  static const _gold = Color(0xFFF2C65C);

  @override
  void paint(Canvas canvas, Size size) {
    // Warm glow behind the title.
    final glowCentre = Offset(size.width / 2, 52);
    canvas.drawCircle(
      glowCentre,
      150,
      Paint()
        ..shader = RadialGradient(
          colors: [_gold.withValues(alpha: 0.28), _gold.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: glowCentre, radius: 150)),
    );
    // Stars: a fixed pseudo-random scatter in the top half.
    var seed = 7;
    double next() {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed / 0x7fffffff;
    }

    final star = Paint();
    for (var i = 0; i < 46; i++) {
      final x = next() * size.width;
      final y = next() * size.height * 0.42;
      final r = 0.5 + next() * 1.1;
      star.color = Colors.white.withValues(alpha: 0.25 + next() * 0.55);
      canvas.drawCircle(Offset(x, y), r, star);
    }
    _lantern(canvas, Offset(30, 0), 46, 15);
    _lantern(canvas, Offset(size.width - 34, 0), 30, 11);
    _lantern(canvas, Offset(size.width - 78, 0), 18, 8);
  }

  /// A lantern on a string of [drop] length from [top], with a body [half] wide on each side.
  void _lantern(Canvas canvas, Offset top, double drop, double half) {
    final line = Paint()
      ..color = _gold.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(top, top.translate(0, drop), line);
    final cx = top.dx;
    final y0 = top.dy + drop;
    final h = half * 2.5;
    // Glow.
    final centre = Offset(cx, y0 + h / 2);
    canvas.drawCircle(
      centre,
      half * 2.6,
      Paint()
        ..shader = RadialGradient(
          colors: [_gold.withValues(alpha: 0.35), _gold.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: centre, radius: half * 2.6)),
    );
    final body = Path()
      ..moveTo(cx - half * 0.55, y0)
      ..lineTo(cx + half * 0.55, y0)
      ..lineTo(cx + half, y0 + h * 0.4)
      ..lineTo(cx + half * 0.6, y0 + h * 0.85)
      ..lineTo(cx, y0 + h)
      ..lineTo(cx - half * 0.6, y0 + h * 0.85)
      ..lineTo(cx - half, y0 + h * 0.4)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9A6), Color(0xFFD99A2B)],
        ).createShader(Rect.fromLTWH(cx - half, y0, half * 2, h)),
    );
    final rib = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFF7A4A08).withValues(alpha: 0.6);
    canvas.drawLine(Offset(cx, y0), Offset(cx, y0 + h), rib);
    canvas.drawPath(body, rib);
    canvas.drawRect(
      Rect.fromLTWH(cx - half * 0.7, y0 - 3, half * 1.4, 3),
      Paint()..color = const Color(0xFFB9791B),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) => false;
}
