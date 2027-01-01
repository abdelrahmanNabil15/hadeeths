import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';

/// Colours of controls that float over the sky: always light on dark, whatever the theme.
abstract final class SkyGlass {
  static const ink = Color(0xFFFFFBF2);

  /// What stands on [ink]: the chosen segment, the confirm button.
  static const onInk = Color(0xFF1B2A3A);

  static const tint = Color(0x73081A2C);
  static const solid = Color(0xFF14263A);
}

/// A sheet of clear glass floating over a picture (the Home sky): the picture shows through,
/// softened, and the edge catches the light. For a control or a question, never behind reading
/// text. As with the navigation bar, iOS gets the refracting lens and Android one blur with a
/// painted rim; "increase contrast" gets a solid sheet.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = 28,
    this.blur = true,
    this.color = SkyGlass.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Off where there is nothing behind the glass to soften, such as a plain run of colour: on Android
  /// the blur is worked out again for every frame, whatever moved.
  final bool blur;

  /// What the glass is tinted with.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final solid = MediaQuery.highContrastOf(context);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return Stack(
      children: [
        Positioned.fill(
          child: solid
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: SkyGlass.solid,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: SkyGlass.ink),
                  ),
                )
              : ios
              ? LiquidGlassLens(
                  style: LiquidGlassStyle(
                    shape: LiquidGlassShape(
                      cornerStyle:
                          LiquidGlassCornerStyle.continuousRoundedRectangle,
                      cornerRadius: radius,
                    ),
                    specular: const LiquidGlassLight.specular(),
                    color: color,
                    saturation: 1.2,
                    blur: 8,
                    refractionIndex: 1.1,
                    refractionWidth: 16,
                  ),
                )
              : !blur
              ? CustomPaint(painter: _RimPainter(radius, color))
              : ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: CustomPaint(painter: _RimPainter(radius, color)),
                  ),
                ),
        ),
        Padding(padding: padding, child: child),
      ],
    );
  }
}

/// The tint, a sheen falling from the top, and a rim bright at two opposite corners.
class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius, this.color);

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(box, Radius.circular(radius));
    canvas
      ..drawRRect(shape, Paint()..color = color)
      ..drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x1FFFFFFF), Color(0x05FFFFFF), Color(0x0DFFFFFF)],
          ).createShader(box),
      )
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x99FFFFFF),
              Color(0x2EFFFFFF),
              Color(0x1FFFFFFF),
              Color(0x80FFFFFF),
            ],
            stops: [0, 0.35, 0.65, 1],
          ).createShader(box),
      );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.color != color;
}

/// iOS's segmented control, for use on a [GlassPanel]: a light thumb glides to the segment tapped,
/// or follows a finger dragged along it. With large text the segments stack. Short of that, they all shrink together
/// where the longest word would not fit its segment: a word is never broken.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.haptics = const SystemHaptics(),
  });

  /// Each value with its name and a second line, which may be empty.
  final List<(T, String, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final Haptics haptics;

  static const _inset = 3.0;

  /// Concentric with the corners of the [GlassPanel] around it (its radius less its padding).
  static const _radius = 16.0;

  void _choose(T value) {
    if (value == selected) return;
    haptics.selection();
    onSelected(value);
  }

  static TextStyle _style(double shrink) => TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: AppTextSize.meta * shrink,
    height: 1.35,
    fontWeight: FontWeight.w800,
  );

  /// How much smaller the text must be for its longest word to fit a segment [wide] across.
  double _shrink(BuildContext context, double wide) {
    final room = wide - 2 * AppSpacing.xs;
    var longest = 0.0;
    for (final (_, name, detail) in options) {
      final text = TextPainter(
        text: TextSpan(text: '$name\n$detail', style: _style(1)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      // A pixel more than measured, against rounding.
      longest = math.max(longest, text.minIntrinsicWidth + 1);
      text.dispose();
    }
    return longest > room && room > 0 ? room / longest : 1;
  }

  /// How tall the segments are side by side, [wide] in all: what a parent may ask before it lays them
  /// out, and a [LayoutBuilder] cannot say.
  double _tall(BuildContext context, double wide) {
    final each = wide / options.length;
    final style = _style(_shrink(context, each));
    var tallest = 0.0;
    for (final (_, name, detail) in options) {
      var tall = 2 * AppSpacing.sm;
      for (final (line, weight) in [
        (name, FontWeight.w800),
        if (detail.isNotEmpty) (detail, FontWeight.w600),
      ]) {
        final text = TextPainter(
          text: TextSpan(
            text: line,
            style: style.copyWith(fontWeight: weight),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: math.max(0, each - 2 * AppSpacing.xs));
        tall += text.height;
        text.dispose();
      }
      tallest = math.max(tallest, tall);
    }
    return math.max(tallest, AppSizes.minTouchTarget);
  }

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final count = options.length;
    final index = options.indexWhere((o) => o.$1 == selected);
    final along = count < 2 ? 0.0 : -1 + 2 * index / (count - 1);
    const radius = BorderRadius.all(Radius.circular(_radius));
    const thumb = BorderRadius.all(Radius.circular(_radius - _inset));

    void follow(Offset at) {
      final size = (context.findRenderObject()! as RenderBox).size;
      final fraction = stacked
          ? at.dy / size.height
          : rtl
          ? 1 - at.dx / size.width
          : at.dx / size.width;
      _choose(options[(fraction * count).floor().clamp(0, count - 1)].$1);
    }

    List<Widget> segments(double shrink) => [
      for (final (value, name, detail) in options)
        Semantics(
          button: true,
          selected: value == selected,
          inMutuallyExclusiveGroup: true,
          label: detail.isEmpty ? name : '$name $detail',
          excludeSemantics: true,
          onTap: () => _choose(value),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _choose(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: AnimatedDefaultTextStyle(
                  duration: context.motion(AppMotion.medium),
                  curve: AppMotion.standard,
                  textAlign: TextAlign.center,
                  style: _style(shrink).copyWith(
                    fontWeight: FontWeight.w600,
                    color: value == selected ? SkyGlass.onInk : SkyGlass.ink,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if (detail.isNotEmpty) Text(detail),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ];

    return GestureDetector(
      onHorizontalDragUpdate: stacked ? null : (d) => follow(d.localPosition),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x3D000000),
          borderRadius: radius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(_inset),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedAlign(
                  duration: context.motion(AppMotion.medium),
                  curve: AppMotion.standard,
                  alignment: stacked
                      ? AlignmentDirectional(0, along)
                      : AlignmentDirectional(along, 0),
                  child: FractionallySizedBox(
                    widthFactor: stacked ? 1 : 1 / count,
                    heightFactor: stacked ? 1 / count : 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: SkyGlass.ink.withValues(alpha: 0.94),
                        borderRadius: thumb,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (stacked)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: segments(1),
                )
              else
                _KnownHeight(
                  heightAt: (wide) => _tall(context, wide),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        for (final segment in segments(
                          _shrink(context, constraints.maxWidth / count),
                        ))
                          Expanded(child: segment),
                      ],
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

/// Answers for its child how tall it is at a width, for a child that cannot be asked.
class _KnownHeight extends SingleChildRenderObjectWidget {
  const _KnownHeight({required this.heightAt, required super.child});

  final double Function(double width) heightAt;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKnownHeight(heightAt);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderKnownHeight renderObject,
  ) => renderObject
    ..heightAt = heightAt
    ..markNeedsLayout();
}

class _RenderKnownHeight extends RenderProxyBox {
  _RenderKnownHeight(this.heightAt);

  double Function(double width) heightAt;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => heightAt(width);
}
