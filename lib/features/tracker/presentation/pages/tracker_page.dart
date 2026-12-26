import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/features/tracker/presentation/state/tracker_cubit.dart';
import 'package:mynewapp/features/tracker/presentation/state/tracker_review_events.dart';
import 'package:mynewapp/features/tracker/presentation/widgets/prayer_sky.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Mark which of the five prayers were prayed, for today and the six days before. Everything stays
/// on the phone. There are no streaks, scores or reminders to "catch up": a day simply shows what
/// was marked.
class TrackerPage extends StatelessWidget {
  const TrackerPage({
    super.key,
    required this.log,
    required this.services,
    this.haptics = const SystemHaptics(),
  });

  final PrayerLogRepository log;
  final PrayerServices services;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackerCubit(log: log, services: services)..load(),
      child: _MarkedPrayersReporter(child: _TrackerScaffold(haptics: haptics)),
    );
  }
}

class _TrackerScaffold extends StatefulWidget {
  const _TrackerScaffold({required this.haptics});

  final Haptics haptics;

  @override
  State<_TrackerScaffold> createState() => _TrackerScaffoldState();
}

class _TrackerScaffoldState extends State<_TrackerScaffold>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back in front, possibly after midnight: look at the date again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<TrackerCubit>().load();
    }
  }

  Future<void> _confirmDelete() async {
    final l10n = context.l10n;
    final cubit = context.read<TrackerCubit>();
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.trackerDeleteTitle),
        content: Text(l10n.trackerDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.trackerDeleteConfirm),
          ),
        ],
      ),
    );
    if (agreed ?? false) await cubit.deleteAll();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<TrackerCubit, TrackerState>(
      builder: (context, state) => switch (state.status) {
        TrackerStatus.loading => Scaffold(
          appBar: AppBar(title: Text(l10n.trackerTitle)),
          body: const LoadingView(),
        ),
        TrackerStatus.unavailable => Scaffold(
          appBar: AppBar(title: Text(l10n.trackerTitle)),
          body: EmptyView(
            message: l10n.trackerUnavailable,
            icon: Icons.storage_outlined,
          ),
        ),
        TrackerStatus.ready => Scaffold(
          body: _Ready(
            state: state,
            onDelete: _confirmDelete,
            haptics: widget.haptics,
          ),
        ),
      },
    );
  }
}

/// The sky over the chosen day (the sky of now, whatever day is chosen), then the week, then the
/// five prayers to mark.
class _Ready extends StatelessWidget {
  const _Ready({
    required this.state,
    required this.onDelete,
    required this.haptics,
  });

  final TrackerState state;
  final VoidCallback onDelete;
  final Haptics haptics;

  /// The sky's own height, below the title bar.
  static const double _heroHeight = 270;

  void _toggle(BuildContext context, Prayer prayer, {required bool on}) {
    final cubit = context.read<TrackerCubit>();
    final day = state.selected!;
    final marked = state.doneOn(day).length;
    cubit.toggle(prayer, on: on);
    if (!on) return;
    marked + 1 == TrackerState.prayers.length
        ? haptics.alignment()
        : haptics.selection();
  }

  /// A day of this week chosen in the month view: it is shown above, so the page goes back up.
  void _selectFromMonth(BuildContext context, DayKey day) {
    context.read<TrackerCubit>().select(day);
    final scroll = PrimaryScrollController.of(context);
    if (!scroll.hasClients) return;
    final duration = context.motion(AppMotion.page);
    if (duration == Duration.zero) {
      scroll.jumpTo(0);
    } else {
      scroll.animateTo(0, duration: duration, curve: AppMotion.standard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = AppTypography.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<TrackerCubit>();
    final now = cubit.services.clock.now();
    final hour = (state.zone?.wallClockAt(now) ?? now.toLocal()).hour;
    final phase = SkyPhase.of(current: state.moment?.current, hour: hour);
    final selected = state.selected!;
    final isToday = selected == state.today;
    final topInset = MediaQuery.paddingOf(context).top;
    final collapsed = topInset + kToolbarHeight;
    return CustomScrollView(
      // The month view scrolls back up to the chosen day through this controller.
      primary: true,
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: kToolbarHeight + _heroHeight,
          backgroundColor: phase.top,
          foregroundColor: Colors.white,
          // The app's bar theme colours these for its own surface; on the sky they are white.
          iconTheme: const IconThemeData(color: Colors.white),
          actionsIconTheme: const IconThemeData(color: Colors.white),
          titleTextStyle: Theme.of(
            context,
          ).appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.sheet),
            ),
          ),
          title: Text(l10n.trackerTitle),
          actions: [
            PopupMenuButton<int>(
              tooltip: l10n.trackerOptions,
              icon: const AppIcon(Icons.more_vert_rounded),
              onSelected: (_) => onDelete(),
              itemBuilder: (context) => [
                PopupMenuItem<int>(
                  value: 0,
                  child: Row(
                    children: [
                      AppIcon(Icons.delete_outline, color: scheme.error),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(child: Text(l10n.trackerDelete)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          flexibleSpace: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.sheet),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                // 1 when the sky is fully open, 0 once it has shrunk to the title bar.
                final open = ((box.maxHeight - collapsed) / _heroHeight).clamp(
                  0.0,
                  1.0,
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    PrayerSky(phase: phase),
                    Positioned(
                      top: collapsed,
                      left: AppSpacing.lg,
                      right: AppSpacing.lg,
                      bottom: AppSpacing.lg,
                      child: Opacity(
                        opacity: Curves.easeIn.transform(open),
                        child: _HeroContent(
                          state: state,
                          phase: phase,
                          isToday: isToday,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: ContentWidth(
            child: Padding(
              // The week runs closer to the edges than the cards, so that seven days keep a
              // 48-point target each on a small phone.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
              ).withBottomInset(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WeekStrip(state: state, onSelect: cubit.select),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.saveFailed) ...[
                          StatusBanner(
                            message: l10n.trackerSaveFailed,
                            kind: StatusKind.warning,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        for (final prayer in TrackerState.prayers) ...[
                          _PrayerCard(
                            prayer: prayer,
                            time: state.times?[prayer],
                            zone: state.zone,
                            done: state.doneOn(selected).contains(prayer),
                            current: isToday && state.moment?.current == prayer,
                            onTap: (on) => _toggle(context, prayer, on: on),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _MonthView(
                    state: state,
                    onShowMonth: cubit.showMonth,
                    onSelect: (day) => _selectFromMonth(context, day),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppIcon(
                              Icons.lock_outline_rounded,
                              size: AppSizes.iconSmall,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(l10n.trackerIntro, style: type.meta),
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
      ],
    );
  }
}

/// The chosen day on the sky: a ring of five (one per prayer, filling as they are marked, gold
/// when all five are), how many are marked, the date in both calendars, and which prayer's time
/// it is now (on today) or "May Allah accept it" once all five are marked.
class _HeroContent extends StatelessWidget {
  const _HeroContent({
    required this.state,
    required this.phase,
    required this.isToday,
  });

  final TrackerState state;
  final SkyPhase phase;
  final bool isToday;

  static const _white = Colors.white;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final selected = state.selected!;
    final done = state.doneOn(selected);
    final total = TrackerState.prayers.length;
    final complete = done.length == total;
    final hijri = state.hijri;
    final current = state.moment?.current;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: l10n.trackerCount(
                digits.format(done.length),
                digits.format(total),
              ),
              excludeSemantics: true,
              child: SizedBox.square(
                dimension: 124,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (final (i, prayer) in TrackerState.prayers.indexed)
                      Positioned.fill(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: done.contains(prayer) ? 1 : 0),
                          duration: context.motion(AppMotion.emphasis),
                          curve: AppMotion.standard,
                          builder: (context, fill, _) => CustomPaint(
                            painter: _SegmentPainter(
                              index: i,
                              count: total,
                              fill: fill,
                              color: complete ? _gold : _white,
                              rtl:
                                  Directionality.of(context) ==
                                  TextDirection.rtl,
                            ),
                          ),
                        ),
                      ),
                    AnimatedSwitcher(
                      duration: context.motion(AppMotion.medium),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: complete
                          ? const AppIcon(
                              Icons.check_rounded,
                              key: ValueKey('complete'),
                              size: 56,
                              color: _gold,
                            )
                          : AppIcon(
                              _phaseIcon(phase),
                              key: ValueKey(phase),
                              size: 48,
                              color: _white,
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.trackerCount(
                digits.format(done.length),
                digits.format(total),
              ),
              style: const TextStyle(
                fontSize: AppTextSize.heading,
                fontWeight: FontWeight.w700,
                color: _white,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              [
                gregorianDateText(l10n, digits, selected.date),
                if (hijri != null) hijriDateText(l10n, digits, hijri),
              ].join('  ·  '),
              style: const TextStyle(
                fontSize: AppTextSize.meta,
                fontWeight: FontWeight.w500,
                color: _white,
              ),
            ),
            if (complete) ...[
              const SizedBox(height: AppSpacing.md),
              _HeroPill(
                icon: Icons.auto_awesome_rounded,
                text: l10n.trackerAccepted,
                accent: _gold,
              ),
            ] else if (isToday && current != null && current.isPrayer) ...[
              const SizedBox(height: AppSpacing.md),
              _HeroPill(
                icon: Icons.schedule_rounded,
                text: l10n.trackerNow(prayerName(l10n, current)),
                accent: _white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

const _gold = Color(0xFFFFD27A);

IconData _phaseIcon(SkyPhase phase) => switch (phase) {
  SkyPhase.dawn => Icons.wb_twilight_rounded,
  SkyPhase.morning || SkyPhase.noon => Icons.wb_sunny_rounded,
  SkyPhase.afternoon => Icons.light_mode_rounded,
  SkyPhase.sunset => Icons.brightness_6_rounded,
  SkyPhase.night => Icons.nightlight_round,
};

/// A darkened pill on the sky, so its white words keep their contrast over the light parts.
class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.icon,
    required this.text,
    required this.accent,
  });

  final IconData icon;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: Colors.black.withValues(alpha: 0.28),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 18, color: accent),
          const SizedBox(width: AppSpacing.sm),
          Text(
            text,
            style: TextStyle(
              fontSize: AppTextSize.meta,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the ring's five arcs: a faint track, and the part filled so far.
class _SegmentPainter extends CustomPainter {
  const _SegmentPainter({
    required this.index,
    required this.count,
    required this.fill,
    required this.color,
    required this.rtl,
  });

  final int index;
  final int count;
  final double fill;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    const gap = 0.16;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    final sweep = math.pi * 2 / count - gap;
    // Fajr at the top, then on round in the direction of reading: clockwise left to right,
    // mirrored (anticlockwise) right to left.
    final ltrStart = -math.pi / 2 + gap / 2 + index * (math.pi * 2 / count);
    final start = rtl ? math.pi - ltrStart : ltrStart;
    final direction = rtl ? -1.0 : 1.0;
    Paint paint(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = c;
    canvas.drawArc(
      rect,
      start,
      direction * sweep,
      false,
      paint(color.withValues(alpha: 0.22)),
    );
    if (fill > 0) {
      canvas.drawArc(
        rect,
        start,
        direction * sweep * fill,
        false,
        paint(color),
      );
    }
  }

  @override
  bool shouldRepaint(_SegmentPainter old) =>
      old.fill != fill || old.color != color || old.rtl != rtl;
}

/// The week in order, oldest first: each day its name, its date and five dots, one per prayer.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.state, required this.onSelect});

  final TrackerState state;
  final ValueChanged<DayKey> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final day in state.days.reversed)
              Expanded(
                child: _DayCell(
                  day: day,
                  isToday: day == state.today,
                  isSelected: day == state.selected,
                  marked: state.doneOn(day).length,
                  onTap: () => onSelect(day),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.marked,
    required this.onTap,
  });

  final DayKey day;
  final bool isToday;
  final bool isSelected;
  final int marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final total = TrackerState.prayers.length;
    final fullName = isToday
        ? l10n.trackerToday
        : weekdayName(l10n, day.weekday);
    // English names are cut to three letters to fit seven across ("Wed"); Arabic names are
    // short enough already. The full name is read out.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = arabic || isToday ? fullName : fullName.substring(0, 3);
    final foreground = isSelected ? scheme.onPrimary : scheme.onSurface;
    final dot = isSelected ? scheme.onPrimary : scheme.primary;
    return Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label: l10n.trackerDayLabel(
        '$fullName ${digits.format(day.day)}',
        digits.format(marked),
        digits.format(total),
      ),
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: AnimatedContainer(
            duration: context.motion(AppMotion.short),
            curve: AppMotion.standard,
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: isSelected ? scheme.primary : null,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: isToday && !isSelected
                  ? Border.all(color: scheme.primary, width: 1.5)
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    digits.format(day.day),
                    style: AppTypography.of(context).number.copyWith(
                      fontSize: AppTextSize.heading,
                      fontWeight: FontWeight.w800,
                      color: foreground,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    for (var i = 0; i < total; i++)
                      AnimatedContainer(
                        duration: context.motion(AppMotion.short),
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < marked ? dot : dot.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A prayer to mark: its picture and colour for the time of day, its name and time, and a round
/// check that fills when it is marked. The whole card is the switch.
class _PrayerCard extends StatelessWidget {
  const _PrayerCard({
    required this.prayer,
    required this.time,
    required this.zone,
    required this.done,
    required this.current,
    required this.onTap,
  });

  final Prayer prayer;
  final DateTime? time;
  final TimeZoneRules? zone;
  final bool done;

  /// It is this prayer's time now (on today).
  final bool current;
  final ValueChanged<bool> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final (icon, accent) = _prayerLook(context, prayer);
    final name = prayerName(l10n, prayer);
    final clock = time == null || zone == null
        ? null
        : formatClock(
            zone!.wallClockAt(time!),
            arabic: Localizations.localeOf(context).languageCode == 'ar',
            use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
            digits: context.digits,
          );
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      checked: done,
      label: clock == null ? name : l10n.trackerPrayerLabel(name, clock),
      excludeSemantics: true,
      onTap: () => onTap(!done),
      child: AnimatedContainer(
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.standard,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: done
              ? Color.alphaBlend(
                  accent.withValues(alpha: 0.12),
                  scheme.surfaceContainerLowest,
                )
              : scheme.surfaceContainerLowest,
          border: Border.all(
            color: done || current
                ? accent.withValues(alpha: 0.7)
                : scheme.outlineVariant,
            width: current ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onTap(!done),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.14),
                    ),
                    child: AppIcon(icon, color: accent),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: AppTextSize.body + 1,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (clock != null)
                          Row(
                            children: [
                              if (current) ...[
                                AppIcon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                              ],
                              Flexible(
                                child: Text(
                                  clock,
                                  style: AppTypography.of(context).meta
                                      .copyWith(
                                        fontWeight: current
                                            ? FontWeight.w700
                                            : null,
                                      ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(done),
                    tween: Tween(begin: done ? 0.7 : 1, end: 1),
                    duration: context.motion(AppMotion.medium),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: AnimatedContainer(
                      duration: context.motion(AppMotion.short),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done ? accent : Colors.transparent,
                        border: Border.all(
                          color: done ? accent : scheme.outline,
                          width: 2,
                        ),
                      ),
                      child: done
                          ? AppIcon(
                              Icons.check_rounded,
                              size: AppSizes.iconSmall,
                              color: scheme.surface,
                            )
                          : null,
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

/// Each prayer's picture and colour, after the sky at its time.
(IconData, Color) _prayerLook(BuildContext context, Prayer prayer) {
  final light = Theme.of(context).colorScheme.brightness == Brightness.light;
  Color pick(int day, int night) => Color(light ? day : night);
  return switch (prayer) {
    Prayer.fajr => (Icons.wb_twilight_rounded, pick(0xFF5B4FB0, 0xFFB2A8F2)),
    Prayer.dhuhr => (Icons.wb_sunny_rounded, pick(0xFF1A6FA6, 0xFF8CC8F0)),
    Prayer.asr => (Icons.light_mode_rounded, pick(0xFFA8650F, 0xFFE8B75A)),
    Prayer.maghrib => (
      Icons.brightness_6_rounded,
      pick(0xFFB4492A, 0xFFF09A78),
    ),
    _ => (Icons.nightlight_round, pick(0xFF34407E, 0xFF9AA8F0)),
  };
}

/// A month as a calendar: each day a small ring that fills with the prayers marked on it (a full
/// disc for all five). Days of this week can be chosen; the others are only shown. Nothing is
/// counted or totalled.
class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.state,
    required this.onShowMonth,
    required this.onSelect,
  });

  final TrackerState state;
  final ValueChanged<int> onShowMonth;
  final ValueChanged<DayKey> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final material = MaterialLocalizations.of(context);
    final month = state.month!;
    final today = state.today!;
    final firstColumn = material.firstDayOfWeekIndex;
    // DateTime counts Monday as 1 and Sunday as 7; the localisations count Sunday as 0.
    int column(DayKey day) => (day.weekday % 7 - firstColumn + 7) % 7;
    final next = DateTime.utc(month.year, month.month + 1);
    final length = DayKey.fromWallClock(next).addDays(-1).day;
    final cells = <DayKey?>[
      for (var i = 0; i < column(month); i++) null,
      for (var d = 1; d <= length; d++) DayKey(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final week = state.days.toSet();
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l10n.trackerPreviousMonth,
                onPressed: () => onShowMonth(-1),
                icon: const AppIcon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    '${gregorianMonthName(l10n, month.month)} '
                    '${digits.format(month.year)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.body + 1,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.trackerNextMonth,
                onPressed: state.canShowNextMonth ? () => onShowMonth(1) : null,
                icon: const AppIcon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      material.narrowWeekdays[(firstColumn + i) % 7],
                      textAlign: TextAlign.center,
                      style: AppTypography.of(
                        context,
                      ).meta.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var row = 0; row < cells.length; row += 7)
            Row(
              children: [
                for (final day in cells.sublist(row, row + 7))
                  Expanded(
                    child: day == null
                        ? const SizedBox(height: AppSizes.minTouchTarget)
                        : _MonthDay(
                            day: day,
                            marked: state.doneOn(day).length,
                            isToday: day == today,
                            isSelected: day == state.selected,
                            isFuture: day.isAfter(today),
                            onTap: week.contains(day)
                                ? () => onSelect(day)
                                : null,
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MonthDay extends StatelessWidget {
  const _MonthDay({
    required this.day,
    required this.marked,
    required this.isToday,
    required this.isSelected,
    required this.isFuture,
    required this.onTap,
  });

  final DayKey day;
  final int marked;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;

  /// Only the days of this week can be chosen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final total = TrackerState.prayers.length;
    final full = marked == total;
    final number = Text(
      digits.format(day.day),
      style: AppTypography.of(context).number.copyWith(
        fontSize: AppTextSize.meta,
        fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
        color: full
            ? scheme.onPrimary
            : isFuture
            ? scheme.onSurfaceVariant
            : scheme.onSurface,
      ),
    );
    final circle = SizedBox.square(
      dimension: 38,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: full ? scheme.primary : null,
          border: isSelected
              ? Border.all(color: scheme.onSurface, width: 2)
              : isToday
              ? Border.all(color: scheme.primary, width: 1.5)
              : null,
        ),
        child: CustomPaint(
          painter: full || isFuture
              ? null
              : _DayRingPainter(
                  fill: marked / total,
                  color: scheme.primary,
                  track: scheme.onSurface.withValues(alpha: 0.10),
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
          child: Center(child: FittedBox(child: number)),
        ),
      ),
    );
    final cell = SizedBox(
      height: AppSizes.minTouchTarget,
      child: Center(child: circle),
    );
    final label = l10n.trackerDayLabel(
      '${digits.format(day.day)} ${gregorianMonthName(l10n, day.month)}',
      digits.format(marked),
      digits.format(total),
    );
    if (isFuture) return ExcludeSemantics(child: cell);
    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: onTap == null
          ? cell
          : InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: cell,
            ),
    );
  }
}

/// A thin ring around a day of the month, filled by the share of its prayers that are marked.
class _DayRingPainter extends CustomPainter {
  const _DayRingPainter({
    required this.fill,
    required this.color,
    required this.track,
    required this.rtl,
  });

  final double fill;
  final Color color;
  final Color track;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.0;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    Paint paint(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = c;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint(track));
    if (fill <= 0) return;
    // From the top, round in the direction of reading.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      (rtl ? -1 : 1) * math.pi * 2 * fill,
      false,
      paint(color),
    );
  }

  @override
  bool shouldRepaint(_DayRingPainter old) =>
      old.fill != fill ||
      old.color != color ||
      old.track != track ||
      old.rtl != rtl;
}

/// Tells the rating logic when the user marks a prayer as prayed (not when the page loads what was
/// marked before). It remembers the state it last saw, because a listener is only given the new one.
class _MarkedPrayersReporter extends StatefulWidget {
  const _MarkedPrayersReporter({required this.child});

  final Widget child;

  @override
  State<_MarkedPrayersReporter> createState() => _MarkedPrayersReporterState();
}

class _MarkedPrayersReporterState extends State<_MarkedPrayersReporter> {
  late TrackerState _seen = context.read<TrackerCubit>().state;

  @override
  Widget build(BuildContext context) =>
      BlocListener<TrackerCubit, TrackerState>(
        listener: (context, state) {
          final previous = _seen;
          _seen = state;
          final review = ReviewScope.maybeOf(context);
          if (review == null) return;
          for (final key in newlyMarked(previous, state)) {
            review.recordAction(key);
          }
        },
        child: widget.child,
      );
}
