import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// A countdown as a clock face whose digits stay in their places: only the one that changes
/// slides, a little and softly, as the numbers of the iPhone's clock do. With reduced motion it
/// just changes.
class RollingClock extends StatelessWidget {
  const RollingClock(this.text, {super.key, required this.style});

  /// `H:MM:SS`, always read left to right.
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    );
    // The widest digit decides every digit's place, whatever the font does with its figures.
    var cell = 0.0;
    for (var digit = 0; digit < 10; digit++) {
      painter
        ..text = TextSpan(text: '$digit', style: style)
        ..layout();
      if (painter.width > cell) cell = painter.width;
    }
    painter.dispose();

    final marks = text.split('');
    final duration = context.motion(AppMotion.medium);
    return RepaintBoundary(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, mark) in marks.indexed)
              if (mark == ':')
                Text(mark, style: style)
              else
                SizedBox(
                  // Counted from the end, so losing the tens of hours moves nothing else.
                  key: ValueKey(marks.length - i),
                  width: cell,
                  child: AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: AppMotion.enter,
                    switchOutCurve: AppMotion.exit,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: Offset(
                            0,
                            child.key == ValueKey(mark) ? -0.28 : 0.28,
                          ),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      mark,
                      key: ValueKey(mark),
                      style: style,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
