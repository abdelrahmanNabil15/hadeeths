import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// [next] (degrees) moved by whole turns so it is within 180 degrees of [previous]. An animation
/// between the two then takes the short way round (359 to 1 is a 2 degree move, not 358).
double unwrapAngle(double previous, double next) {
  var delta = (next - previous) % 360;
  if (delta > 180) delta -= 360;
  return previous + delta;
}

/// Builds with [angle] following each new value, so a dial that receives a reading about every
/// degree turns in one continuous movement: every frame closes a share of what is left, and a new
/// reading only moves the goal (it never restarts the movement). Only the drawing is eased: the
/// reading itself (and anything derived from it, such as "aligned") is untouched. A missing angle
/// is shown at once, and the next one appears without sweeping in from an old position. With
/// "remove animations" on it follows the reading directly.
class SmoothAngle extends StatefulWidget {
  const SmoothAngle({super.key, required this.angle, required this.builder});

  final double? angle;
  final Widget Function(BuildContext context, double? angle) builder;

  @override
  State<SmoothAngle> createState() => _SmoothAngleState();
}

class _SmoothAngleState extends State<SmoothAngle>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double? _shown;
  double? _target;

  /// Closer than this, in degrees, is there.
  static const _rest = 0.05;

  @override
  void initState() {
    super.initState();
    // Here, not on first use: with an angle that never changed, that would be in dispose, where a
    // ticker can no longer be made.
    _ticker = createTicker(_tick);
    _shown = _target = widget.angle;
  }

  @override
  void didUpdateWidget(SmoothAngle old) {
    super.didUpdateWidget(old);
    final next = widget.angle;
    final shown = _shown;
    if (next == null || shown == null) {
      _shown = _target = next;
    } else {
      _target = unwrapAngle(shown, next);
      if (context.motion(AppMotion.instant) == Duration.zero) _shown = _target;
    }
    if (_shown == _target) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final passed = elapsed - _last;
    _last = elapsed;
    final target = _target!;
    // Two thirds of the way in half of [AppMotion.instant], whatever the frame rate.
    final share =
        1 -
        math.exp(-2 * passed.inMicroseconds / AppMotion.instant.inMicroseconds);
    setState(() => _shown = _shown! + (target - _shown!) * share);
    if ((target - _shown!).abs() < _rest) {
      _shown = target;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shown);
}
