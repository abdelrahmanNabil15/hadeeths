import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';

/// Opens a card studio over the whole app, the floating navigation bar included.
Future<void> openCardStudio(BuildContext context, WidgetBuilder page) =>
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(appRoute<void>(builder: page));

/// The page picture cards are made on: it takes the colours of the card in the middle, and its
/// controls lie on one sheet of glass over them.
class CardStudio extends StatelessWidget {
  const CardStudio({
    super.key,
    required this.title,
    required this.mood,
    required this.carousel,
    required this.controls,
    this.action,
    this.trailing,
  });

  final String title;

  /// Two colours of the card in the middle.
  final (Color, Color) mood;
  final Widget carousel;
  final Widget controls;

  /// Stays in reach at the foot of the screen, however long the controls are.
  final Widget? action;

  /// Across from the close button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final (top, bottom) = mood;
    final action = this.action;
    const foot = EdgeInsets.only(bottom: AppSpacing.lg);
    // Larger text makes the controls taller: the card gives way so that they stay on the screen.
    final text = MediaQuery.textScalerOf(context).scale(10) / 10;
    final share = (0.63 - (text - 1) * 0.43).clamp(0.5, 0.63);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: top,
        body: AnimatedContainer(
          duration: context.motion(AppMotion.emphasis),
          curve: AppMotion.standard,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(top, Colors.black, 0.25)!,
                Color.lerp(bottom, top, 0.25)!,
                Color.lerp(bottom, Colors.black, 0.45)!,
              ],
              stops: const [0, 0.6, 1],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopBar(title: title, trailing: trailing),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: action == null
                          ? foot.withBottomInset(context)
                          : foot,
                      children: [
                        SizedBox(
                          height: math.max(260, constraints.maxHeight * share),
                          child: carousel,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ContentWidth(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                            ),
                            // Only the page's own colours are behind it.
                            child: GlassPanel(blur: false, child: controls),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (action != null)
                  ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ).withBottomInset(context),
                      child: action,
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

/// The designs side by side on a gentle curve, the one in the middle nearest.
class CardCarousel extends StatefulWidget {
  const CardCarousel({
    super.key,
    required this.count,
    required this.initial,
    required this.aspectRatio,
    required this.label,
    required this.onChanged,
    required this.itemBuilder,
    this.onTapCurrent,
  });

  final int count;
  final int initial;

  /// Each card's width over its height.
  final double Function(int card) aspectRatio;

  /// What a screen reader says for the card in the middle.
  final String label;
  final ValueChanged<int> onChanged;
  final IndexedWidgetBuilder itemBuilder;

  /// A tap on the card in the middle; a tap on a neighbour always brings it there.
  final VoidCallback? onTapCurrent;

  @override
  State<CardCarousel> createState() => _CardCarouselState();
}

class _CardCarouselState extends State<CardCarousel> {
  late final _pages = PageController(
    // The neighbours look in from the sides.
    viewportFraction: 0.72,
    initialPage: widget.initial,
  );
  late int _at = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _step(int by) {
    if (by == 0) return widget.onTapCurrent?.call();
    final to = _at + by;
    if (to < 0 || to >= widget.count) return;
    if (context.reduceMotion) return _pages.jumpToPage(to);
    _pages.animateToPage(
      to,
      duration: AppMotion.page,
      curve: AppMotion.standard,
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.label,
    onIncrease: _at + 1 < widget.count ? () => _step(1) : null,
    onDecrease: _at > 0 ? () => _step(-1) : null,
    value: '${_at + 1}',
    increasedValue: _at + 1 < widget.count ? '${_at + 2}' : null,
    decreasedValue: _at > 0 ? '$_at' : null,
    excludeSemantics: true,
    child: PageView.builder(
      controller: _pages,
      itemCount: widget.count,
      onPageChanged: (i) {
        setState(() => _at = i);
        widget.onChanged(i);
      },
      itemBuilder: (context, i) => AnimatedBuilder(
        animation: _pages,
        builder: (context, card) {
          final at = _pages.position.hasContentDimensions
              ? _pages.page ?? i.toDouble()
              : _at.toDouble();
          final rtl = Directionality.of(context) == TextDirection.rtl;
          final off = (i - at).clamp(-1.0, 1.0) * (rtl ? -1 : 1);
          if (context.reduceMotion) return card!;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..rotateY(-off * 0.42)
              ..scaleByDouble(1 - off.abs() * 0.1, 1 - off.abs() * 0.1, 1, 1),
            child: card,
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Center(
            child: GestureDetector(
              onTap: () => _step(i - _at),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio(i),
                child: widget.itemBuilder(context, i),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A card on the page, with its rounded corners and shadow; the shared image has neither.
class CardFrame extends StatelessWidget {
  const CardFrame({super.key, required this.painter, this.radius = 22});

  final CustomPainter painter;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: const Color(0x73000000),
          blurRadius: radius,
          offset: Offset(0, radius * 0.45),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: RepaintBoundary(
        child: StillPaint(painter: painter, child: const SizedBox.expand()),
      ),
    ),
  );
}

/// A round button of glass, as at the top of a studio.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.minTouchTarget,
    child: GlassPanel(
      blur: false,
      radius: AppSizes.minTouchTarget / 2,
      padding: EdgeInsets.zero,
      child: IconButton(
        tooltip: label,
        padding: EdgeInsets.zero,
        color: SkyGlass.ink,
        icon: AppIcon(icon, color: SkyGlass.ink),
        onPressed: onTap,
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      children: [
        GlassIconButton(
          icon: Icons.close,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w800,
                color: SkyGlass.ink,
              ),
            ),
          ),
        ),
        trailing ?? const SizedBox(width: AppSizes.minTouchTarget),
      ],
    ),
  );
}

/// One choice in a row of them on glass.
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.standard,
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? SkyGlass.ink : const Color(0x3D000000),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: AppTextSize.meta,
            fontWeight: FontWeight.w700,
            color: selected ? SkyGlass.onInk : SkyGlass.ink,
          ),
        ),
      ),
    ),
  );
}

/// The page's one main action, solid on the glass.
class GlassShareButton extends StatelessWidget {
  const GlassShareButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressableScale(
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: SkyGlass.ink,
        foregroundColor: SkyGlass.onInk,
        disabledBackgroundColor: SkyGlass.ink.withValues(alpha: 0.6),
        disabledForegroundColor: SkyGlass.onInk,
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: busy ? null : onTap,
      icon: const AppIcon(Icons.share, color: SkyGlass.onInk),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
    ),
  );
}
