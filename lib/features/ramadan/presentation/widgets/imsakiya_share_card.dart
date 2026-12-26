import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_labels.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_table.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The shared picture: 360 x 450, rendered at a pixel ratio of 3 for 1080 x 1350.
const imsakiyaShareSize = Size(360, 450);

/// Where the tent ends and the paper with the tables begins.
const _hem = 84.0;

/// The cloth along the foot, with the app's name.
const _foot = 32.0;

/// The month in two columns on paper hung under a khayameya tent with its lanterns. It always
/// uses the light palette and ignores the text size setting, so the picture looks the same for
/// everyone.
///
/// Hierarchy, top to bottom: the title, the year, the place and months, the two tables, the
/// signature and the disclaimer.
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
    const cloth = ClothColors.light;
    const scheme = AppPalette.light;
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
          colorScheme: scheme,
        ),
        // Its own text defaults: the card is drawn outside the screen's scaffold.
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox.fromSize(
            size: imsakiyaShareSize,
            child: CustomPaint(
              painter: _CardPainter(paper: scheme.surface),
              child: Column(
                children: [
                  SizedBox(
                    height: _hem - 9,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n.imsakiyaTitle,
                          style: TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: 32,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: cloth.cream,
                          ),
                        ),
                        Text(
                          l10n.imsakiyaHeading('${table.season.hijriYear}'),
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.3,
                            fontWeight: FontWeight.w800,
                            color: cloth.ochre,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 33),
                  Text(
                    where,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        // Laid out wider than the card: the height scales it down to fit.
                        width: imsakiyaShareSize.width + 8,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ImsakiyaTable(rows: first, compact: true),
                            ),
                            const SizedBox(width: 10),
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
                  const SizedBox(height: 6),
                  SizedBox(
                    height: _foot,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                      child: Row(
                        children: [
                          Text(
                            l10n.appName,
                            style: TextStyle(
                              fontFamily: AppFonts.editorial,
                              fontSize: 17,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: cloth.ochre,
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
                                  color: cloth.cream,
                                ),
                              ),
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
      ),
    );
  }
}

/// The tent with its lanterns above, the paper, and the cloth foot. Deterministic, no images.
class _CardPainter extends CustomPainter {
  const _CardPainter({required this.paper});

  final Color paper;

  static const _cloth = ClothColors.light;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = paper)
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, size.width, _hem));
    TentPainter.plain(canvas, _cloth, Size(size.width, _hem));
    canvas.restore();
    paintValance(canvas, _cloth, size.width, _hem, size: 0.62);
    // A tall lantern and a short one at each side, over the cloth.
    for (final (x, cord, field) in [
      (26.0, 6.0, 62.0),
      (62.0, 0.0, 40.0),
      (size.width - 62, 0.0, 40.0),
      (size.width - 26, 6.0, 62.0),
    ]) {
      paintLantern(canvas, _cloth, Offset(x, 0), cord: cord, field: field);
    }
    final foot = Rect.fromLTWH(0, size.height - _foot, size.width, _foot);
    canvas.drawRect(foot, Paint()..color = _cloth.ground);
    final teeth = (size.width / 12).round();
    final w = size.width / teeth;
    final saw = Path()..moveTo(0, foot.top - 1);
    for (var i = 0; i < teeth; i++) {
      saw
        ..lineTo(i * w, foot.top + 3)
        ..lineTo((i + 0.5) * w, foot.top + 8)
        ..lineTo((i + 1) * w, foot.top + 3);
    }
    saw
      ..lineTo(size.width, foot.top - 1)
      ..close();
    canvas
      ..patch(saw, _cloth.madder, edge: _cloth.cream, edgeWidth: 0.9)
      ..drawRect(
        Rect.fromLTWH(0, foot.top - 1.5, size.width, 2),
        Paint()..color = _cloth.ochre,
      );
  }

  @override
  bool shouldRepaint(_CardPainter old) => old.paper != paper;
}
