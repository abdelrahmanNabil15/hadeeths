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
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(colors.hero, Colors.white, 0.1)!,
                  colors.hero,
                  Color.lerp(colors.hero, Colors.black, 0.45)!,
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GeometricPattern(
                    color: colors.onHero.withValues(alpha: 0.06),
                    tileSize: 56,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  child: Column(
                    children: [
                      Icon(
                        Icons.nightlight_round,
                        size: 16,
                        color: colors.heroAccent,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.imsakiyaTitle,
                        style: TextStyle(
                          fontFamily: AppFonts.editorial,
                          fontSize: 34,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: colors.heroAccent,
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
