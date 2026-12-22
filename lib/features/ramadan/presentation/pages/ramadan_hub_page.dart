import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_tent.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// "تجهيزات رمضان": the preparation items in one place, each with where it stands. Everything
/// here is optional and opens its own screen; nothing is counted or required.
class RamadanHubPage extends StatefulWidget {
  const RamadanHubPage({
    super.key,
    required this.clock,
    this.bag,
    this.qada,
    this.facts,
    this.bagPage,
    this.qadaPage,
    this.imsakiyaPage,
  });

  final Clock clock;
  final BagRepository? bag;
  final QadaRepository? qada;
  final RamadanFacts? facts;

  /// The screens of the items; an item without one is not listed.
  final WidgetBuilder? bagPage;
  final WidgetBuilder? qadaPage;
  final WidgetBuilder? imsakiyaPage;

  @override
  State<RamadanHubPage> createState() => _RamadanHubPageState();
}

class _RamadanHubPageState extends State<RamadanHubPage> {
  late final RamadanHubCubit _cubit = RamadanHubCubit(
    clock: widget.clock,
    bag: widget.bag,
    qada: widget.qada,
    facts: widget.facts,
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  /// Opens an item and reads the hub again when the user comes back, so the status is fresh.
  Future<void> _open(WidgetBuilder page) async {
    await Navigator.of(context).push(appRoute<void>(builder: page));
    if (mounted) await _cubit.load();
  }

  /// Stitches in a progress line, at most; longer plans are drawn to scale.
  static const _maxStitches = 30;

  static ({int done, int total}) _stitches(double progress, int steps) {
    final total = steps.clamp(1, _maxStitches);
    return (done: (progress * total).ceil().clamp(0, total), total: total);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: ModalRoute.of(context)?.canPop ?? false
            ? _TentBackButton(cloth: cloth)
            : null,
      ),
      body: BlocBuilder<RamadanHubCubit, RamadanHubSnapshot?>(
        bloc: _cubit,
        builder: (context, snapshot) {
          final bag = snapshot?.bag;
          final bagActive = bag != null && bag.hasPlan;
          final qada = snapshot?.qada;
          final planned = qada != null && qada.hasPlan;
          final bagItem = widget.bagPage == null
              ? null
              : _HubItem(
                  featured: true,
                  emblem: RamadanEmblem.bag,
                  title: l10n.ramadanBagTitle,
                  subtitle: bagActive
                      ? premiumLocalized(
                          digits,
                          l10n.bagFilled((bag.progress * 100).floor()),
                        )
                      : l10n.hubBagIdle,
                  status: bagActive ? l10n.hubChipActive : l10n.hubChipStart,
                  invites: !bagActive,
                  stitches: bagActive
                      ? _stitches(bag.progress, BagSnapshot.daysToFill)
                      : null,
                  onTap: () => _open(widget.bagPage!),
                );
          final items = <Widget>[
            if (widget.qadaPage != null)
              _HubItem(
                emblem: RamadanEmblem.qada,
                title: l10n.qadaTitle,
                subtitle: !planned
                    ? l10n.hubQadaIdle
                    : qada.finished
                    ? l10n.qadaFinished
                    : premiumLocalized(
                        digits,
                        l10n.qadaProgress(qada.done, qada.total),
                      ),
                status: !planned
                    ? l10n.hubChipStart
                    : qada.finished
                    ? l10n.hubChipDone
                    : l10n.hubChipActive,
                invites: !planned,
                stitches: planned
                    ? _stitches(qada.done / qada.total, qada.total)
                    : null,
                onTap: () => _open(widget.qadaPage!),
              ),
            if (widget.imsakiyaPage != null)
              _HubItem(
                emblem: RamadanEmblem.imsakiya,
                title: l10n.imsakiyaTitle,
                subtitle: l10n.imsakiyaApprox,
                status: l10n.hubChipReady,
                onTap: () => _open(widget.imsakiyaPage!),
              ),
          ];
          return ListView(
            padding: EdgeInsets.zero.withBottomInset(context),
            children: [
              RamadanTent(child: _Countdown(days: snapshot?.daysToRamadan)),
              const _Title(),
              ContentWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Text(
                    l10n.hubSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.meta,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              if (bagItem != null)
                ClothBand(child: ContentWidth(child: bagItem)),
              ContentWidth(
                child: Column(
                  children: [
                    for (final (i, item) in items.indexed) ...[
                      if (i > 0)
                        Divider(
                          height: AppBorders.hairline,
                          indent: AppSpacing.xl,
                          endIndent: AppSpacing.xl,
                          color: scheme.outlineVariant,
                        ),
                      item,
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The screen's name, between the tent's lanterns.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.ramadanPrepTitle;
    final style = TextStyle(
      fontFamily: AppFonts.editorial,
      fontSize: 38,
      height: 1.25,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final longestWord = painter.minIntrinsicWidth;
    painter.dispose();
    return TentLanterns(
      longestWord: longestWord,
      child: Semantics(
        header: true,
        child: Text(title, textAlign: TextAlign.center, style: style),
      ),
    );
  }
}

/// Back, on a small round of the tent's own cloth so it stays clear of the pattern under it.
class _TentBackButton extends StatelessWidget {
  const _TentBackButton({required this.cloth});

  final ClothColors cloth;

  @override
  Widget build(BuildContext context) => Center(
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cloth.ground,
        border: Border.all(color: cloth.ochre, width: AppBorders.emphasis),
      ),
      child: BackButton(color: cloth.cream),
    ),
  );
}

/// The days left, in the middle of the rosette: the number as large as it goes, its words around
/// it. One and two days have no number in Arabic and are written out; with no date to count to,
/// a star takes the place.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.days});

  final int? days;

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    final days = this.days;
    if (days == null || days <= 0) {
      return ExcludeSemantics(child: CustomPaint(painter: _CentreStar(cloth)));
    }
    // Countdowns use Latin digits.
    final phrase = context.l10n.hubDaysIn(days);
    final number = RegExp(r'\d+').firstMatch(phrase);
    final words = TextStyle(
      fontSize: AppTextSize.meta,
      height: 1.35,
      fontWeight: FontWeight.w700,
      color: cloth.ink,
    );
    return Semantics(
      label: phrase,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: number == null
              ? SizedBox(
                  width: 96,
                  child: Text(
                    phrase,
                    textAlign: TextAlign.center,
                    // Large to begin with; scaled further its words would break in the round.
                    textScaler: TextScaler.noScaling,
                    style: words.copyWith(fontSize: AppTextSize.title),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phrase.substring(0, number.start).trim(),
                      style: words,
                    ),
                    Text(
                      number[0]!,
                      // Already the largest thing on the screen.
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontFamily: AppFonts.editorial,
                        fontSize: 62,
                        height: 0.86,
                        leadingDistribution: TextLeadingDistribution.even,
                        fontWeight: FontWeight.w700,
                        color: cloth.ink,
                      ),
                    ),
                    Text(phrase.substring(number.end).trim(), style: words),
                  ],
                ),
        ),
      ),
    );
  }
}

class _CentreStar extends CustomPainter {
  const _CentreStar(this.cloth);

  final ClothColors cloth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas
      ..patch(ClothCut.star(c, 8, r * 0.72, r * 0.5), cloth.madder)
      ..patch(ClothCut.star(c, 8, r * 0.42, r * 0.29), cloth.ochre);
  }

  @override
  bool shouldRepaint(_CentreStar old) => old.cloth != cloth;
}

/// One preparation item: its cloth picture, its name, where it stands, and the stitches sewn so
/// far. No box around it; the featured one is larger
/// and lies on a [ClothBand].
class _HubItem extends StatelessWidget {
  const _HubItem({
    required this.emblem,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
    this.stitches,
    this.invites = false,
    this.featured = false,
  });

  final RamadanEmblem emblem;
  final String title;
  final String subtitle;

  /// Read out with the item; on screen only an item not started yet shows it.
  final String status;
  final bool invites;
  final bool featured;
  final ({int done, int total})? stitches;
  final VoidCallback onTap;

  static const _pictures = 76.0;
  static const _featuredPicture = 132.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final stitches = this.stitches;
    return Semantics(
      button: true,
      label: '$title. $subtitle. $status',
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            canRequestFocus: false,
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: Row(
                children: [
                  // One column for the pictures, so every name starts on the same line.
                  SizedBox(
                    width: featured ? _featuredPicture : _pictures,
                    child: Center(
                      child: ClothEmblem(
                        emblem,
                        size: featured ? _featuredPicture : _pictures,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: featured ? 32 : 25,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: featured ? cloth.cream : scheme.onSurface,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: AppTextSize.meta,
                            height: 1.5,
                            color: featured
                                ? cloth.cream.withValues(alpha: 0.82)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        if (stitches != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          StitchProgress(
                            done: stitches.done,
                            total: stitches.total,
                            onCloth: featured,
                          ),
                        ],
                        if (invites)
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: AppTextSize.body,
                              height: 1.8,
                              fontWeight: FontWeight.w800,
                              color: featured ? cloth.ochre : cloth.thread,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left
                        : Icons.chevron_right,
                    size: AppSizes.iconSmall,
                    color: featured ? cloth.ochre : scheme.outline,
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
