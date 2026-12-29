import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A [CustomPaint] for a detailed picture that seldom changes: it is drawn once and kept as an
/// image until its painter, its size or the screen's density changes.
///
/// Anything moving on the screen has the graphics chip draw every visible picture again, frame
/// after frame. For blurs and woven cloth that alone took longer than a frame on a mid-range
/// phone. What [painter] draws outside its own size is cut off.
class StillPaint extends StatefulWidget {
  const StillPaint({super.key, required this.painter, this.child});

  final CustomPainter painter;
  final Widget? child;

  @override
  State<StillPaint> createState() => _StillPaintState();
}

class _StillPaintState extends State<StillPaint> with WidgetsBindingObserver {
  final _still = _Still();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// The graphics memory holding the image may be lost while the app is away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_still.clear);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _still.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _StillPainter(
      widget.painter,
      _still,
      MediaQuery.devicePixelRatioOf(context),
    ),
    child: widget.child,
  );
}

/// The image as last drawn, and what it was drawn from.
class _Still {
  ui.Image? image;
  CustomPainter? _painter;
  Size? _size;
  double? _pixelRatio;

  bool matches(CustomPainter painter, Size size, double pixelRatio) {
    final drawn = _painter;
    return image != null &&
        drawn != null &&
        size == _size &&
        pixelRatio == _pixelRatio &&
        drawn.runtimeType == painter.runtimeType &&
        !painter.shouldRepaint(drawn);
  }

  ui.Image of(CustomPainter painter, Size size, double pixelRatio) {
    if (matches(painter, size, pixelRatio)) return image!;
    clear();
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(pixelRatio), size);
    final picture = recorder.endRecording();
    image = picture.toImageSync(
      (size.width * pixelRatio).ceil(),
      (size.height * pixelRatio).ceil(),
    );
    picture.dispose();
    _painter = painter;
    _size = size;
    _pixelRatio = pixelRatio;
    return image!;
  }

  void clear() {
    image?.dispose();
    image = null;
  }
}

class _StillPainter extends CustomPainter {
  const _StillPainter(this.painter, this.still, this.pixelRatio);

  final CustomPainter painter;
  final _Still still;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas
      ..save()
      ..scale(1 / pixelRatio)
      ..drawImage(
        still.of(painter, size, pixelRatio),
        Offset.zero,
        Paint()..filterQuality = FilterQuality.low,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_StillPainter old) =>
      still.image == null ||
      old.pixelRatio != pixelRatio ||
      old.painter.runtimeType != painter.runtimeType ||
      painter.shouldRepaint(old.painter);
}
