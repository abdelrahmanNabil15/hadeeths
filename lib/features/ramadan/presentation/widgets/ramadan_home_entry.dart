import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_art.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// What Home shows for the preparation: a small row to the hub at all times, and from 1 Shaban
/// until Ramadan a big card that starts the bag, while the bag has not been started.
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

class _RamadanHomeEntryState extends State<RamadanHomeEntry> {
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

  Future<void> _open(WidgetBuilder page) async {
    await Navigator.of(context).push(appRoute<void>(builder: page));
    if (mounted) await _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RamadanHubCubit, RamadanHubSnapshot?>(
      bloc: _cubit,
      builder: (context, snapshot) {
        if (snapshot == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snapshot.showHomeCard) ...[
              _BigCard(onTap: () => _open(widget.bagPage)),
              const SizedBox(height: AppSpacing.md),
            ],
            _HubRow(onTap: () => _open(widget.hubPage)),
          ],
        );
      },
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(30);
    return Semantics(
      button: true,
      label: '${l10n.ramadanBagTitle}. ${l10n.homeTagline}. ${l10n.homeCta}',
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: ClipRRect(
          borderRadius: radius,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF14664C), Color(0xFF0A3B2F)],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GeometricPattern(
                    color: Colors.white.withValues(alpha: 0.05),
                    tileSize: 64,
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    canRequestFocus: false,
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const BagArt(height: 120),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: colors.heroAccent.withValues(
                                            alpha: 0.6,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        l10n.homeBadge,
                                        style: TextStyle(
                                          fontSize: AppTextSize.meta - 1,
                                          fontWeight: FontWeight.w700,
                                          color: colors.heroAccent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      l10n.ramadanBagTitle,
                                      style: const TextStyle(
                                        fontFamily: AppFonts.editorial,
                                        fontSize: 30,
                                        height: 1.2,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      l10n.homeTagline,
                                      style: TextStyle(
                                        fontSize: AppTextSize.meta,
                                        height: 1.5,
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF2D88B), Color(0xFFD4A94A)],
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    l10n.homeCta,
                                    style: const TextStyle(
                                      fontSize: AppTextSize.heading,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF3B2A06),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFF3B2A06),
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _HubRow extends StatelessWidget {
  const _HubRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(24);
    return Semantics(
      button: true,
      label: l10n.ramadanPrepTitle,
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: scheme.surfaceContainerLowest,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              canRequestFocus: false,
              borderRadius: radius,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: colors.goldSoft,
                        ),
                        child: Icon(
                          Icons.nightlight_round,
                          color: colors.gold,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.ramadanPrepTitle,
                              style: const TextStyle(
                                fontSize: AppTextSize.heading,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${l10n.imsakiyaTitle} · ${l10n.qadaTitle} · ${l10n.ramadanBagTitle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppTextSize.meta,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left
                            : Icons.chevron_right,
                        color: scheme.onSurfaceVariant,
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
