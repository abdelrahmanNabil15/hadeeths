import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// One tip, and where on the screen its feature is.
class TipStep {
  const TipStep({required this.tip, required this.target, this.area});

  final Tip tip;

  /// The feature's own context; null once it has left the screen.
  final BuildContext? Function() target;
  final Rect Function(Size size)? area;
}

/// The screen blurred, but for one feature, with a note beside it that says what it does.
class TipRoute extends PopupRoute<void> {
  TipRoute({required this.steps, required this.onSeen});

  final List<TipStep> steps;
  final Future<void> Function(Iterable<Tip> tips) onSeen;

  bool get _still {
    final context = navigator?.context;
    return context != null &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
  }

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => _still ? Duration.zero : AppMotion.page;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _TipPage(route: this);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}

class _TipPage extends StatefulWidget {
  const _TipPage({required this.route});

  final TipRoute route;

  @override
  State<_TipPage> createState() => _TipPageState();
}

class _TipPageState extends State<_TipPage> {
  int _index = 0;
  Rect? _hole;

  /// Whether the feature is in view, so its place is worth measuring.
  bool _found = false;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  List<TipStep> get _steps => widget.route.steps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also when the screen turns or its text grows: the feature may then be out of view.
    MediaQuery.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _find());
  }

  /// Brings the feature into view and lights it. One that is gone is passed over.
  Future<void> _find() async {
    if (!mounted) return;
    final target = _steps[_index].target();
    if (target == null) return _next();
    if (Scrollable.maybeOf(target) != null && _steps[_index].area == null) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.4,
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.standard,
      );
    }
    if (!mounted) return;
    if (_place() == null) return _next();
    setState(() => _found = true);
    await widget.route.onSeen([_steps[_index].tip]);
  }

  /// Where the feature is on the screen now.
  Rect? _place() {
    final target = _steps[_index].target();
    final box = target != null && target.mounted
        ? target.findRenderObject()
        : null;
    final screen = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (screen is! RenderBox || !screen.hasSize) return null;
    final part = _steps[_index].area?.call(box.size) ?? Offset.zero & box.size;
    return MatrixUtils.transformRect(box.getTransformTo(null), part)
        .shift(-screen.localToGlobal(Offset.zero))
        .inflate(AppSpacing.xs)
        .intersect((Offset.zero & screen.size).deflate(AppSpacing.xs));
  }

  /// After every frame there is, whatever drew it: the page under the tip may still be moving.
  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final place = _found ? _place() : null;
    if (place != null && place != _hole) setState(() => _hole = place);
    _follow();
  });

  void _next() {
    if (_index == _steps.length - 1) return _close();
    setState(() {
      _index++;
      _found = false;
    });
    _find();
  }

  void _close() {
    if (mounted) Navigator.of(context).pop();
  }

  /// Leaving early is an answer to the rest of them too.
  void _skip() {
    widget.route.onSeen([for (final step in _steps) step.tip]);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final hole = _hole;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          widget.route.onSeen([for (final step in _steps) step.tip]);
        }
      },
      child: hole == null
          ? const SizedBox.expand()
          : TweenAnimationBuilder<Rect?>(
              tween: RectTween(end: hole),
              duration: context.motion(AppMotion.medium),
              curve: AppMotion.standard,
              builder: (context, lit, note) =>
                  _Spotlight(hole: lit!, note: note!),
              child: _Note(
                key: ValueKey(_index),
                tip: _steps[_index].tip,
                last: _index == _steps.length - 1,
                onNext: _next,
                onSkip: _skip,
              ),
            ),
    );
  }
}

class _Spotlight extends StatelessWidget {
  const _Spotlight({required this.hole, required this.note});

  final Rect hole;
  final Widget note;

  static const _blur = 7.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final colors = AppColors.of(context);
    final radius = Radius.circular(
      math.min(AppRadius.sheet, hole.shortestSide / 2),
    );
    final lit = RRect.fromRectAndRadius(hole, radius);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final above = hole.top - media.padding.top;
        final below = height - hole.bottom - media.padding.bottom;
        final under = below >= above;
        return Stack(
          children: [
            Positioned.fill(
              child: ClipPath(
                clipper: _AllBut(lit),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: media.highContrast ? 0.8 : 0.42,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: hole,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(radius),
                    border: Border.all(color: colors.heroAccent, width: 2),
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              top: under
                  ? hole.bottom + AppSpacing.lg
                  : media.padding.top + AppSpacing.sm,
              bottom: under
                  ? media.padding.bottom + AppSpacing.sm
                  : height - hole.top + AppSpacing.lg,
              child: Align(
                alignment: under ? Alignment.topCenter : Alignment.bottomCenter,
                child: ContentWidth(child: note),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Everything but the lit feature.
class _AllBut extends CustomClipper<Path> {
  const _AllBut(this.lit);

  final RRect lit;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(lit);

  @override
  bool shouldReclip(_AllBut old) => old.lit != lit;
}

class _Note extends StatelessWidget {
  const _Note({
    super.key,
    required this.tip,
    required this.last,
    required this.onNext,
    required this.onSkip,
  });

  final Tip tip;
  final bool last;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final (title, body) = switch (tip) {
      Tip.khatma => (l10n.tipKhatmaTitle, l10n.tipKhatmaBody),
      Tip.recitation => (l10n.tipRecitationTitle, l10n.tipRecitationBody),
      Tip.riwayat => (l10n.tipRiwayatTitle, l10n.tipRiwayatBody),
      Tip.shareVerse => (l10n.tipShareTitle, l10n.tipShareBody),
      Tip.qada => (l10n.qadaTitle, l10n.tipQadaBody),
      Tip.greetings => (l10n.greetingTitle, l10n.tipGreetingsBody),
    };
    return Material(
      color: colors.hero,
      borderRadius: BorderRadius.circular(AppRadius.sheet),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 25,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: colors.heroAccent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: AppTextSize.body,
                      height: 1.6,
                      color: colors.onHero,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumBigButton(
              label: last ? l10n.tipDone : l10n.tipNext,
              gold: true,
              onTap: onNext,
            ),
            if (!last)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: colors.onHero),
                onPressed: onSkip,
                child: Text(l10n.tipSkip),
              ),
          ],
        ),
      ),
    );
  }
}
