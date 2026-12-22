import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_night_hero.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: BlocBuilder<RamadanHubCubit, RamadanHubSnapshot?>(
        bloc: _cubit,
        builder: (context, snapshot) {
          final days = snapshot?.daysToRamadan;
          final cards = <Widget>[
            if (widget.bagPage != null)
              _HubCard(
                featured: true,
                icon: Icons.backpack_outlined,
                title: l10n.ramadanBagTitle,
                subtitle: snapshot?.bag?.hasPlan == true
                    ? premiumLocalized(
                        digits,
                        l10n.bagFilled((snapshot!.bag!.progress * 100).floor()),
                      )
                    : l10n.hubBagIdle,
                chip: snapshot?.bag?.hasPlan == true
                    ? l10n.hubChipActive
                    : l10n.hubChipStart,
                progress: snapshot?.bag?.hasPlan == true
                    ? snapshot!.bag!.progress
                    : null,
                colors: colors,
                onTap: () => _open(widget.bagPage!),
              ),
            if (widget.qadaPage != null) _qada(context, snapshot, colors),
            if (widget.imsakiyaPage != null)
              _HubCard(
                icon: Icons.calendar_month_outlined,
                title: l10n.imsakiyaTitle,
                subtitle: l10n.imsakiyaApprox,
                chip: l10n.hubChipReady,
                colors: colors,
                onTap: () => _open(widget.imsakiyaPage!),
              ),
          ];
          return ListView(
            padding: EdgeInsets.zero.withBottomInset(context),
            children: [
              Stack(
                children: [
                  const Positioned.fill(child: RamadanNightHero()),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 400),
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          MediaQuery.paddingOf(context).top + kToolbarHeight,
                          AppSpacing.lg,
                          AppSpacing.xl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (days != null && days > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                                child: Text(
                                  // Countdowns use Latin digits.
                                  l10n.hubDaysIn(days),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppTextSize.meta,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              l10n.ramadanPrepTitle,
                              style: const TextStyle(
                                fontFamily: AppFonts.editorial,
                                fontSize: 46,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l10n.hubSubtitle,
                              style: TextStyle(
                                fontSize: AppTextSize.body,
                                height: 1.5,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ColoredBox(
                color: scheme.surface,
                child: ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _Grid(cards: cards),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _qada(BuildContext context, RamadanHubSnapshot? s, AppColors colors) {
    final l10n = context.l10n;
    final digits = context.digits;
    final q = s?.qada;
    final planned = q != null && q.hasPlan;
    return _HubCard(
      icon: Icons.event_available_outlined,
      title: l10n.qadaTitle,
      subtitle: !planned
          ? l10n.hubQadaIdle
          : q.finished
          ? l10n.qadaFinished
          : premiumLocalized(digits, l10n.qadaProgress(q.done, q.total)),
      chip: !planned
          ? l10n.hubChipStart
          : q.finished
          ? l10n.hubChipDone
          : l10n.hubChipActive,
      progress: planned ? q.done / q.total : null,
      colors: colors,
      onTap: () => _open(widget.qadaPage!),
    );
  }
}

/// The featured item (first) takes the whole width; the rest sit two to a row.
class _Grid extends StatelessWidget {
  const _Grid({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < cards.length) {
      final card = cards[i] as _HubCard;
      if (card.featured) {
        rows.add(card);
        i++;
      } else {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: card),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: i + 1 < cards.length ? cards[i + 1] : const SizedBox(),
                ),
              ],
            ),
          ),
        );
        i += 2;
      }
      rows.add(const SizedBox(height: AppSpacing.md));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.chip,
    required this.colors,
    required this.onTap,
    this.progress,
    this.featured = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String chip;
  final double? progress;
  final bool featured;
  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = featured ? Colors.white : scheme.onSurface;
    final muted = featured
        ? Colors.white.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(26);
    return Semantics(
      button: true,
      label: '$title. $subtitle. $chip',
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: featured
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF14664C), Color(0xFF0A3B2F)],
                  )
                : null,
            color: featured ? null : scheme.surfaceContainerLowest,
            border: Border.all(
              color: featured ? colors.heroAccent : scheme.outlineVariant,
              width: featured ? 1.5 : 1,
            ),
            boxShadow: AppShadows.soft(scheme),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              canRequestFocus: false,
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: featured
                                ? Colors.white.withValues(alpha: 0.14)
                                : scheme.primaryContainer,
                          ),
                          child: Icon(
                            icon,
                            size: 26,
                            color: featured
                                ? colors.heroAccent
                                : scheme.primary,
                          ),
                        ),
                        Flexible(
                          child: _Chip(label: chip, featured: featured),
                        ),
                      ],
                    ),
                    SizedBox(height: featured ? AppSpacing.lg : AppSpacing.xl),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: AppTextSize.heading,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        color: muted,
                      ),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress!.clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: featured
                              ? Colors.white.withValues(alpha: 0.18)
                              : scheme.surfaceContainerHighest,
                          color: featured ? colors.gold : scheme.primary,
                        ),
                      ),
                    ],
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

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.featured});

  final String label;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: featured
            ? Colors.white.withValues(alpha: 0.9)
            : scheme.primaryContainer,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: AppTextSize.meta - 1,
          fontWeight: FontWeight.w800,
          color: featured ? const Color(0xFF0A3B2F) : scheme.primary,
        ),
      ),
    );
  }
}
