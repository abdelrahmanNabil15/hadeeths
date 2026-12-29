import 'dart:ui' as ui;

import 'package:flutter/material.dart';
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
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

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
                    color: SkyGlass.tint,
                    saturation: 1.2,
                    blur: 8,
                    refractionIndex: 1.1,
                    refractionWidth: 16,
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: CustomPaint(painter: _RimPainter(radius)),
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
  const _RimPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(box, Radius.circular(radius));
    canvas
      ..drawRRect(shape, Paint()..color = SkyGlass.tint)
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
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}

/// iOS's segmented control, for use on a [GlassPanel]: a light thumb glides to the segment tapped,
/// or follows a finger dragged along it. With large text the segments stack instead of shrinking.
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

    final segments = [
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
                  style: TextStyle(
                    fontFamily: AppFonts.ui,
                    fontSize: AppTextSize.meta,
                    height: 1.35,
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
                  children: segments,
                )
              else
                Row(children: [for (final s in segments) Expanded(child: s)]),
            ],
          ),
        ),
      ),
    );
  }
}
