import 'package:flutter/material.dart';

/// The app's icon, drawn: an open mushaf on its stand (see branding/app_icon).
abstract final class AppMark {
  static void paint(Canvas canvas, Rect at) {
    const green = Color(0xFF0E4A3A);
    canvas
      ..save()
      ..translate(at.left, at.top)
      ..scale(at.width / 200, at.height / 200)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 200, 200),
          const Radius.circular(46),
        ),
        Paint()..color = const Color(0xFFD9B566),
      );
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    final stand = line(green, 9);
    canvas
      ..drawLine(const Offset(66, 163), const Offset(136, 112), stand)
      ..drawLine(const Offset(134, 163), const Offset(64, 112), stand);
    // The right page, then the same one mirrored.
    for (final side in const [1.0, -1.0]) {
      canvas
        ..save()
        ..translate(100, 0)
        ..scale(side, 1);
      final page = Path()
        ..moveTo(0, 47)
        ..cubicTo(14, 38, 40, 37, 70, 40)
        ..lineTo(70, 113)
        ..cubicTo(40, 110, 14, 113, 0, 122)
        ..close();
      canvas
        ..drawPath(page, Paint()..color = const Color(0xFFFFFAEE))
        ..drawPath(page, line(green, 6));
      for (var i = 0; i < 5; i++) {
        final y = 65.0 + i * 9.5;
        canvas.drawPath(
          Path()
            ..moveTo(12, y + 2)
            ..quadraticBezierTo(34, y - 3, 58, y - 1),
          line(const Color(0xFF6F9486), 2.6),
        );
      }
      canvas
        ..drawCircle(
          const Offset(34, 51),
          5,
          Paint()..color = const Color(0xFFC79A3E),
        )
        ..restore();
    }
    canvas.restore();
  }
}
