import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';
import 'package:mynewapp/features/adhkar/presentation/widgets/adhkar_style.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The adhkar: the ones for this time of day on a large card to start at once, then every
/// category as a tile showing how far it has gone. Progress lasts while the app is open.
class AdhkarPage extends StatelessWidget {
  const AdhkarPage({
    super.key,
    required this.repository,
    this.haptics = const SystemHaptics(),
    this.now,
    this.cubit,
  });

  final AdhkarRepository repository;
  final Haptics haptics;

  /// Progress shared with the rest of the app (the home section); the page keeps its own when
  /// not given.
  final AdhkarCubit? cubit;

  /// The clock that picks the adhkar for now; the device's own when not given.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      appBar: AppBar(title: Text(context.l10n.adhkarTitle)),
      body: BlocBuilder<AdhkarCubit, AdhkarState>(
        builder: (context, state) => switch (state.status) {
          AdhkarStatus.loading => const LoadingView(),
          AdhkarStatus.failed => const _LoadFailed(),
          AdhkarStatus.ready => _Hub(
            state: state,
            suggested: suggestedAdhkar((now ?? DateTime.now)()),
          ),
        },
      ),
    );
    final shared = cubit;
    return shared != null
        ? BlocProvider.value(value: shared, child: scaffold)
        : BlocProvider(
            create: (_) =>
                AdhkarCubit(repository: repository, haptics: haptics)..load(),
            child: scaffold,
          );
  }
}

/// Opens a category's session over this page, sharing its progress.
void _openSession(BuildContext context, AdhkarCategory category) {
  final cubit = context.read<AdhkarCubit>();
  Navigator.of(context).push(
    appRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AdhkarSessionPage(category: category),
      ),
    ),
  );
}

class _Hub extends StatelessWidget {
  const _Hub({required this.state, required this.suggested});

  final AdhkarState state;
  final AdhkarCategory suggested;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
      children: [
        ContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NowCard(category: suggested, state: state),
              const SizedBox(height: AppSpacing.xl),
              SectionHeading(l10n.adhkarAll),
              const SizedBox(height: AppSpacing.sm),
              _CategoryGrid(state: state),
              const SizedBox(height: AppSpacing.xl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(
                    Icons.menu_book_outlined,
                    size: AppSizes.iconSmall,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.adhkarSource,
                      style: AppTypography.of(context).meta,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The adhkar for this time of day, on the emerald card with the category's own colour glowing
/// from its corner, and one button to start or carry on.
class _NowCard extends StatelessWidget {
  const _NowCard({required this.category, required this.state});

  final AdhkarCategory category;
  final AdhkarState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    final style = AdhkarStyle.of(context, category);
    final total = state.of(category).length;
    final done = state.doneIn(category);
    final complete = state.allDone(category);
    final started = state.said[category] != null;
    final progress = total == 0 ? 0.0 : done / total;
    final action = complete
        ? l10n.adhkarRestart
        : started
        ? l10n.adhkarContinue
        : l10n.adhkarStart;
    void open() {
      if (complete) context.read<AdhkarCubit>().restart(category);
      _openSession(context, category);
    }

    return PressableScale(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: AppCard(
            color: colors.hero,
            borderColor: colors.hero,
            onTap: open,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: AlignmentDirectional.topEnd.resolve(
                          Directionality.of(context),
                        ),
                        radius: 1.1,
                        colors: [
                          style.accent.withValues(alpha: 0.45),
                          style.accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: GeometricPattern(
                    color: colors.heroAccent.withValues(alpha: 0.08),
                    tileSize: 44,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg + AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _Chip(
                                label: l10n.adhkarNow,
                                color: colors.heroAccent,
                              ),
                            ),
                          ),
                          ExcludeSemantics(
                            child: _Medallion(
                              icon: style.icon,
                              color: colors.heroAccent,
                              size: 56,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        style.title,
                        style: AppTypography.of(
                          context,
                        ).editorialTitle.copyWith(color: colors.onHero),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.adhkarProgress(
                          digits.format(done),
                          digits.format(total),
                        ),
                        style: TextStyle(
                          fontSize: AppTextSize.meta,
                          fontWeight: FontWeight.w600,
                          color: colors.onHeroMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ProgressBar(
                        value: progress,
                        color: colors.heroAccent,
                        track: colors.onHero.withValues(alpha: 0.16),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ExcludeSemantics(
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.minTouchTarget,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: colors.heroAccent,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  action,
                                  style: TextStyle(
                                    fontSize: AppTextSize.body,
                                    fontWeight: FontWeight.w700,
                                    color: colors.hero,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppIcon(
                                complete
                                    ? Icons.restart_alt_rounded
                                    : Icons.play_arrow_rounded,
                                color: colors.hero,
                              ),
                            ],
                          ),
                        ),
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

/// Every category, two to a row (one at large text sizes so the words never squeeze).
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.state});

  final AdhkarState state;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, box) {
        final perRow = box.maxWidth < 2 * 160 * scale + AppSpacing.md ? 1 : 2;
        final categories = AdhkarCategory.values;
        final rows = <Widget>[];
        for (var i = 0; i < categories.length; i += perRow) {
          final row = categories.skip(i).take(perRow).toList();
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < perRow; j++) ...[
                    if (j > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: j < row.length
                          ? _CategoryTile(category: row[j], state: state)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              row,
            ],
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.state});

  final AdhkarCategory category;
  final AdhkarState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final style = AdhkarStyle.of(context, category);
    final total = state.of(category).length;
    final done = state.doneIn(category);
    final complete = state.allDone(category);
    return PressableScale(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: AppCard(
            borderColor: complete
                ? style.accent
                : style.accent.withValues(alpha: 0.25),
            onTap: () => _openSession(context, category),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart.resolve(
                    Directionality.of(context),
                  ),
                  end: AlignmentDirectional.bottomEnd.resolve(
                    Directionality.of(context),
                  ),
                  colors: [
                    style.accent.withValues(alpha: 0.16),
                    style.accent.withValues(alpha: 0.02),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: _Medallion(
                            icon: style.icon,
                            color: style.accent,
                            size: 44,
                          ),
                        ),
                        const Spacer(),
                        if (complete)
                          AppIcon(
                            Icons.check_circle_rounded,
                            color: style.accent,
                            semanticLabel: l10n.adhkarFinish,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      style.title,
                      style: TextStyle(
                        fontSize: AppTextSize.body + 1,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        color: scheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.adhkarProgress(
                        digits.format(done),
                        digits.format(total),
                      ),
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ProgressBar(
                      value: total == 0 ? 0 : done / total,
                      color: style.accent,
                      track: scheme.onSurface.withValues(alpha: 0.08),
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

/// A round badge holding the category's picture.
class _Medallion extends StatelessWidget {
  const _Medallion({
    required this.icon,
    required this.color,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: AppIcon(icon, color: color, size: size * 0.5),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(Icons.schedule_rounded, size: 16, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: AppTextSize.meta,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded bar that slides to its new length.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: context.motion(AppMotion.emphasis),
        curve: AppMotion.standard,
        builder: (context, value, _) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            color: color,
            backgroundColor: track,
          ),
        ),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.adhkarLoadFailed,
              textAlign: TextAlign.center,
              style: AppTypography.of(context).body,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.tonal(
              onPressed: context.read<AdhkarCubit>().load,
              child: Text(l10n.adhkarRetry),
            ),
          ],
        ),
      ),
    );
  }
}
