import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/petal_medallion.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/reload_on_show.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// What Home shows for the preparation, from 1 Shaban until Ramadan starts: a small row to the
/// hub, and a big card that starts the bag while it has not been started. Nothing at other times,
/// not even the gap above it.
class RamadanHomeEntry extends StatefulWidget {
  const RamadanHomeEntry({
    super.key,
    required this.clock,
    required this.hubPage,
    required this.bagPage,
    this.bag,
    this.qada,
    this.facts,
  });

  final Clock clock;
  final BagRepository? bag;
  final QadaRepository? qada;
  final RamadanFacts? facts;
  final WidgetBuilder hubPage;
  final WidgetBuilder bagPage;

  @override
  State<RamadanHomeEntry> createState() => _RamadanHomeEntryState();
}

class _RamadanHomeEntryState extends State<RamadanHomeEntry>
    with WidgetsBindingObserver, ReloadOnShow {
  late final RamadanHubCubit _cubit = RamadanHubCubit(
    clock: widget.clock,
    bag: widget.bag,
    qada: widget.qada,
    facts: widget.facts,
  );

  @override
  void reload() => _cubit.load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _open(WidgetBuilder page) async {
    await Navigator.of(context).push(appRoute<void>(builder: page));
    if (mounted) await _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RamadanHubCubit, RamadanHubSnapshot?>(
      bloc: _cubit,
      builder: (context, snapshot) {
        if (snapshot == null || !snapshot.preparing) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.xl),
            if (snapshot.showHomeCard) ...[
              _BigCard(onTap: () => _open(widget.bagPage)),
              const SizedBox(height: AppSpacing.md),
            ],
            _HubRow(
              days: snapshot.daysToRamadan,
              onTap: () => _open(widget.hubPage),
            ),
          ],
        );
      },
    );
  }
}

/// Starts the bag: the packed bag on a panel of the tent.
class _BigCard extends StatelessWidget {
  const _BigCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cloth = ClothColors.of(context);
    return Semantics(
      button: true,
      label: '${l10n.ramadanBagTitle}. ${l10n.homeTagline}. ${l10n.homeCta}',
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: StillPaint(
            painter: _PanelPainter(cloth),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                canRequestFocus: false,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const ClothEmblem(ClothFigure.bag, size: 124),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.homeBadge,
                                  style: TextStyle(
                                    fontSize: AppTextSize.meta - 1,
                                    height: 1.5,
                                    fontWeight: FontWeight.w700,
                                    color: cloth.ochre,
                                  ),
                                ),
                                Text(
                                  l10n.ramadanBagTitle,
                                  style: TextStyle(
                                    fontFamily: AppFonts.editorial,
                                    fontSize: 32,
                                    height: 1.3,
                                    fontWeight: FontWeight.w700,
                                    color: cloth.cream,
                                  ),
                                ),
                                Text(
                                  l10n.homeTagline,
                                  style: TextStyle(
                                    fontSize: AppTextSize.meta,
                                    height: 1.6,
                                    color: cloth.cream.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PremiumBigButton(
                        label: l10n.homeCta,
                        gold: true,
                        onTap: onTap,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    TentPainter.plain(canvas, cloth, size);
    canvas
      ..restore()
      ..stitches(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            (Offset.zero & size).deflate(7),
            const Radius.circular(AppRadius.sheet - 7),
          ),
        ),
        cloth.ochre.withValues(alpha: 0.8),
        width: 1.3,
        dash: 4.5,
        gap: 3.5,
      );
  }

  @override
  bool shouldRepaint(_PanelPainter old) => old.cloth != cloth;
}

/// The way to the hub: a small tent with the same flower and the days left in it.
class _HubRow extends StatelessWidget {
  const _HubRow({required this.days, required this.onTap});

  final int? days;
  final VoidCallback onTap;

  /// How much smaller the edge is than the hub's.
  static const _edge = 0.46;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final days = this.days;
    final counting = days != null && days > 0;
    final radius = BorderRadius.circular(AppRadius.sheet);
    return Semantics(
      button: true,
      label: counting
          ? '${l10n.ramadanPrepTitle}. ${l10n.hubDaysIn(days)}'
          : l10n.ramadanPrepTitle,
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            canRequestFocus: false,
            onTap: onTap,
            child: StillPaint(
              painter: _EdgePainter(cloth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xl + AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    PetalMedallion(
                      size: 84,
                      petals: 16,
                      sewn: 16,
                      child: counting
                          ? Text(
                              // Countdowns use Latin digits.
                              '$days',
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontFamily: AppFonts.editorial,
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: cloth.ink,
                              ),
                            )
                          : const ClothStar(size: 26),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.ramadanPrepTitle,
                            style: TextStyle(
                              fontFamily: AppFonts.editorial,
                              fontSize: 25,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            counting
                                ? l10n.hubDaysIn(days)
                                : '${l10n.imsakiyaTitle} · ${l10n.qadaTitle} · ${l10n.ramadanBagTitle}',
                            style: TextStyle(
                              fontSize: AppTextSize.meta,
                              height: 1.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppIcon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left
                          : Icons.chevron_right,
                      size: AppSizes.iconSmall,
                      color: scheme.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) =>
      paintValance(canvas, cloth, size.width, 6, size: _HubRow._edge);

  @override
  bool shouldRepaint(_EdgePainter old) => old.cloth != cloth;
}
