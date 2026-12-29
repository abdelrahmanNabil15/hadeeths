import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';
import 'package:mynewapp/features/adhkar/presentation/widgets/adhkar_style.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// One category's adhkar, one at a time. The big round button counts (so does a tap on the
/// words); when a dhikr is complete the next one slides in by itself. The screen fills with the
/// category's colour as the adhkar are finished, and a closing card marks the end.
class AdhkarSessionPage extends StatefulWidget {
  const AdhkarSessionPage({super.key, required this.category});

  final AdhkarCategory category;

  @override
  State<AdhkarSessionPage> createState() => _AdhkarSessionPageState();
}

class _AdhkarSessionPageState extends State<AdhkarSessionPage> {
  /// How long a finished dhikr stays on screen, its tick showing, before the next one comes.
  static final _pause = AppMotion.emphasis * 2;

  late final PageController _pages;
  late int _index;
  Timer? _advance;

  AdhkarCategory get _category => widget.category;

  @override
  void initState() {
    super.initState();
    // Opens on the first dhikr not yet said in full.
    final state = context.read<AdhkarCubit>().state;
    final count = state.of(_category).length;
    _index = 0;
    while (_index < count - 1 && state.isDone(_category, _index)) {
      _index++;
    }
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _advance?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _count() {
    final cubit = context.read<AdhkarCubit>();
    if (!cubit.tap(_category, _index)) return;
    final next = _nextUnsaid(cubit.state);
    if (next == null) return;
    _advance?.cancel();
    _advance = Timer(_pause, () {
      if (mounted) _goTo(next);
    });
  }

  /// The next dhikr still to be said, after the current one and then from the top.
  int? _nextUnsaid(AdhkarState state) {
    final count = state.of(_category).length;
    for (var step = 1; step < count; step++) {
      final i = (_index + step) % count;
      if (!state.isDone(_category, i)) return i;
    }
    return null;
  }

  void _goTo(int index) {
    _advance?.cancel();
    final duration = context.motion(AppMotion.page);
    if (duration == Duration.zero) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: duration,
        curve: AppMotion.standard,
      );
    }
  }

  void _restart() {
    context.read<AdhkarCubit>().restart(_category);
    _goTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final style = AdhkarStyle.of(context, _category);
    return BlocBuilder<AdhkarCubit, AdhkarState>(
      builder: (context, state) {
        final adhkar = state.of(_category);
        final total = adhkar.length;
        final done = state.doneIn(_category);
        final finished = state.allDone(_category);
        final dhikr = adhkar[_index];
        final said = state.saidOf(_category, _index);
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: Text(style.title),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: IconButton(
                  tooltip: l10n.adhkarRestart,
                  onPressed: state.said[_category] == null ? null : _restart,
                  icon: const AppIcon(Icons.restart_alt_rounded),
                ),
              ),
            ],
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              _Backdrop(
                accent: style.accent,
                level: total == 0 ? 0 : done / total,
              ),
              SafeArea(
                child: ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Segments(
                          total: total,
                          current: _index,
                          isDone: (i) => state.isDone(_category, i),
                          accent: style.accent,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.adhkarPosition(
                            digits.format(_index + 1),
                            digits.format(total),
                          ),
                          textAlign: TextAlign.center,
                          style: AppTypography.of(context).meta,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Expanded(
                          child: PageView.builder(
                            controller: _pages,
                            itemCount: total,
                            onPageChanged: (i) {
                              _advance?.cancel();
                              setState(() => _index = i);
                            },
                            // Room below the card for its shadow, which the page view would cut.
                            itemBuilder: (context, i) => Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.xs,
                                0,
                                AppSpacing.xs,
                                AppSpacing.lg,
                              ),
                              child: _DhikrCard(
                                dhikr: adhkar[i],
                                done: state.isDone(_category, i),
                                accent: style.accent,
                                onTap: i == _index ? _count : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.filledTonal(
                              tooltip: l10n.adhkarPrevious,
                              onPressed: _index == 0
                                  ? null
                                  : () => _goTo(_index - 1),
                              icon: const AppIcon(Icons.chevron_left_rounded),
                            ),
                            const SizedBox(width: AppSpacing.xl),
                            _CountButton(
                              said: said,
                              count: dhikr.count,
                              accent: style.accent,
                              onTap: _count,
                            ),
                            const SizedBox(width: AppSpacing.xl),
                            IconButton.filledTonal(
                              tooltip: l10n.adhkarNext,
                              onPressed: _index >= total - 1
                                  ? null
                                  : () => _goTo(_index + 1),
                              icon: const AppIcon(Icons.chevron_right_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
              ),
              if (finished)
                _Completion(
                  title: l10n.adhkarDoneTitle(style.title),
                  accent: style.accent,
                  onDone: () => Navigator.of(context).maybePop(),
                  onRestart: _restart,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The screen's colour: the category's colour glowing in the top corner and rising from the
/// bottom as more of its adhkar are finished.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.accent, required this.level});

  final Color accent;

  /// 0 before anything is said, 1 when every dhikr is complete.
  final double level;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: AlignmentDirectional.topEnd.resolve(
                  Directionality.of(context),
                ),
                radius: 0.9,
                colors: [
                  accent.withValues(alpha: 0.22),
                  accent.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: 0.15 + 0.85 * level),
            duration: context.motion(AppMotion.emphasis),
            curve: AppMotion.standard,
            builder: (context, level, _) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0, level * 0.55, level],
                  colors: [
                    accent.withValues(alpha: 0.38),
                    accent.withValues(alpha: 0.18),
                    accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short bar for each dhikr: filled once it is complete, the current one standing out.
class _Segments extends StatelessWidget {
  const _Segments({
    required this.total,
    required this.current,
    required this.isDone,
    required this.accent,
  });

  final int total;
  final int current;
  final bool Function(int index) isDone;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: AnimatedContainer(
                duration: context.motion(AppMotion.medium),
                height: i == current ? 6 : 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  color: isDone(i)
                      ? accent
                      : i == current
                      ? accent.withValues(alpha: 0.45)
                      : scheme.onSurface.withValues(alpha: 0.12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The dhikr itself on a card: how many times it is said and the source's note above, the words
/// in the reading font, then (on request) its virtue, and where it is narrated. A tap on the card
/// counts, like the button.
class _DhikrCard extends StatefulWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.done,
    required this.accent,
    required this.onTap,
  });

  final Dhikr dhikr;
  final bool done;
  final Color accent;
  final VoidCallback? onTap;

  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  bool _virtueOpen = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final type = AppTypography.of(context);
    final dhikr = widget.dhikr;
    final accent = widget.accent;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final virtue = arabic ? dhikr.virtue : (dhikr.virtueEn ?? dhikr.virtue);
    final reference = arabic
        ? dhikr.reference
        : (dhikr.referenceEn ?? dhikr.reference);
    return AnimatedContainer(
      duration: context.motion(AppMotion.medium),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(
          color: widget.done ? accent : accent.withValues(alpha: 0.3),
          width: widget.done ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: widget.done ? 0.28 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        // The sources write ﷺ as one sign, which only the reading font draws.
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamilyFallback: [AppFonts.reading]),
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  // A short dhikr sits in the middle of the card; a long one scrolls.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0,
                        box.maxHeight - AppSpacing.lg - AppSpacing.xl,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              if (dhikr.count > 1)
                                _Tag(
                                  icon: Icons.repeat_rounded,
                                  label: l10n.adhkarRepeat(
                                    digits.format(dhikr.count),
                                  ),
                                  color: accent,
                                ),
                              if (dhikr.note != null)
                                _Tag(
                                  icon: Icons.info_outline_rounded,
                                  label: dhikr.note!,
                                  color: scheme.onSurfaceVariant,
                                  rtl: true,
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            dhikr.text,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: AppFonts.reading,
                              fontSize: AppTextSize.readingArabic,
                              height: AppLineHeight.readingArabic,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (!arabic && dhikr.translation != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              dhikr.translation!,
                              textAlign: TextAlign.center,
                              style: type.body.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          if (virtue != null) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Center(
                              child: TextButton.icon(
                                onPressed: () =>
                                    setState(() => _virtueOpen = !_virtueOpen),
                                icon: AppIcon(
                                  _virtueOpen
                                      ? Icons.expand_less_rounded
                                      : Icons.auto_awesome_outlined,
                                ),
                                label: Text(l10n.adhkarVirtue),
                              ),
                            ),
                            AnimatedSize(
                              duration: context.motion(AppMotion.medium),
                              curve: AppMotion.standard,
                              alignment: Alignment.topCenter,
                              child: _virtueOpen
                                  ? Container(
                                      margin: const EdgeInsets.only(
                                        top: AppSpacing.sm,
                                      ),
                                      padding: const EdgeInsets.all(
                                        AppSpacing.md,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.control,
                                        ),
                                      ),
                                      child: Text(
                                        virtue,
                                        style: type.body.copyWith(
                                          height: AppLineHeight.body,
                                        ),
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ],
                          if (reference != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              '${l10n.adhkarReference}: $reference',
                              textAlign: TextAlign.center,
                              style: type.meta,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // A tick that pops into the corner when the dhikr is complete.
              PositionedDirectional(
                top: AppSpacing.md,
                end: AppSpacing.md,
                child: ExcludeSemantics(
                  child: AnimatedScale(
                    scale: widget.done ? 1 : 0,
                    duration: context.motion(AppMotion.medium),
                    curve: Curves.easeOutBack,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                      child: AppIcon(
                        Icons.check_rounded,
                        size: AppSizes.iconSmall,
                        color: scheme.surface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.icon,
    required this.label,
    required this.color,
    this.rtl = false,
  });

  final IconData icon;
  final String label;
  final Color color;

  /// The source's own Arabic note, set right to left whatever the app's language.
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 16, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              textDirection: rtl ? TextDirection.rtl : null,
              style: TextStyle(
                fontSize: AppTextSize.meta,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The big round button: a ring fills as the count goes up, the middle shows how many are left,
/// and a tick replaces the number when the dhikr is complete. It bumps and sends out a ring with
/// every count.
class _CountButton extends StatelessWidget {
  const _CountButton({
    required this.said,
    required this.count,
    required this.accent,
    required this.onTap,
  });

  final int said;
  final int count;
  final Color accent;
  final VoidCallback onTap;

  static const double size = 104;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final done = said >= count;
    final progress = count == 0 ? 0.0 : (said / count).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      // Generated in name order: the count, then how many were said.
      label: l10n.adhkarCountLabel(digits.format(count), digits.format(said)),
      hint: l10n.adhkarTapHint,
      liveRegion: true,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        // Counts as the finger lands, so quick taps are never merged.
        onTapDown: (_) => onTap(),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // A ring spreading out and fading with each count.
              if (said > 0)
                IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(said),
                    tween: Tween(begin: 0, end: 1),
                    duration: context.motion(AppMotion.emphasis),
                    curve: AppMotion.standard,
                    builder: (context, t, _) => t >= 1
                        ? const SizedBox.shrink()
                        : Container(
                            width: size + 40 * t,
                            height: size + 40 * t,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.5 * (1 - t)),
                                width: 2,
                              ),
                            ),
                          ),
                  ),
                ),
              TweenAnimationBuilder<double>(
                key: ValueKey(said),
                tween: Tween(begin: said == 0 ? 1 : 0.92, end: 1),
                duration: context.motion(AppMotion.medium),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? Color.alphaBlend(
                            accent.withValues(alpha: 0.22),
                            scheme.surfaceContainerLowest,
                          )
                        : scheme.surfaceContainerLowest,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: context.motion(AppMotion.medium),
                    curve: AppMotion.standard,
                    builder: (context, value, child) => CustomPaint(
                      painter: _RingPainter(
                        progress: value,
                        color: accent,
                        track: scheme.onSurface.withValues(alpha: 0.10),
                      ),
                      child: child,
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: context.motion(AppMotion.short),
                        child: done
                            ? AppIcon(
                                Icons.check_rounded,
                                key: const ValueKey('done'),
                                size: 44,
                                color: accent,
                              )
                            : FittedBox(
                                key: const ValueKey('count'),
                                fit: BoxFit.scaleDown,
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  child: Text(
                                    digits.format(count - said),
                                    style: AppTypography.of(context).number
                                        .copyWith(
                                          fontSize: AppTextSize.display + 6,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurface,
                                        ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

/// The closing card once every dhikr in the category is complete.
class _Completion extends StatelessWidget {
  const _Completion({
    required this.title,
    required this.accent,
    required this.onDone,
    required this.onRestart,
  });

  final String title;
  final Color accent;
  final VoidCallback onDone;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: context.motion(AppMotion.emphasis),
      curve: AppMotion.standard,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
      ),
      child: ColoredBox(
        color: scheme.surface.withValues(alpha: 0.82),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.sheet),
                    border: Border.all(color: accent.withValues(alpha: 0.5)),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.25),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.16),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.6),
                              width: 2,
                            ),
                          ),
                          child: AppIcon(
                            Icons.check_rounded,
                            size: 48,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppTypography.of(context).editorialTitle,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: onDone,
                          child: Text(l10n.adhkarFinish),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: onRestart,
                          icon: const AppIcon(Icons.restart_alt_rounded),
                          label: Text(l10n.adhkarRestart),
                        ),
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
