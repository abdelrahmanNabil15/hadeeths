import 'dart:math' as math;

/// Something hanging that swings and comes to rest, like a lantern on its cord.
class Swing {
  Swing({required this.period, this.damping = 0.85});

  /// Seconds for one full swing; a longer cord is slower.
  final double period;

  /// How fast the swing dies away, per second.
  final double damping;

  /// Radians from hanging straight down, and radians per second.
  double angle = 0;
  double velocity = 0;

  static const _most = 0.62;

  bool get still => angle.abs() < 0.003 && velocity.abs() < 0.011;

  /// A push, in radians per second.
  void push(double by) => velocity = (velocity + by).clamp(-3.2, 3.2);

  /// Held by a finger at [to].
  void hold(double to) {
    angle = to.clamp(-_most, _most);
    velocity = 0;
  }

  /// Moves on by [seconds], exactly, so the frame rate does not change the motion.
  void step(double seconds) {
    if (still) {
      angle = velocity = 0;
      return;
    }
    final w = 2 * math.pi / period;
    final wd = math.sqrt(w * w - damping * damping);
    final e = math.exp(-damping * seconds);
    final c = math.cos(wd * seconds), s = math.sin(wd * seconds);
    final b = (velocity + damping * angle) / wd;
    final next = e * (angle * c + b * s);
    velocity =
        e * ((b * wd - damping * angle) * c - (angle * wd + damping * b) * s);
    angle = next.clamp(-_most, _most);
  }
}

/// A lamp that takes a moment to come on and to go out.
class Lamp {
  Lamp({this.level = 0}) : on = level > 0.5;

  /// 0 (out) to 1 (lit).
  double level;
  bool on;
  double _wait = 0;

  bool get still => level == (on ? 1 : 0);

  /// Lights it, or puts it out, [after] this many seconds.
  void turn({required bool on, double after = 0}) {
    if (this.on == on) return;
    this.on = on;
    _wait = after;
  }

  void finish() {
    level = on ? 1 : 0;
    _wait = 0;
  }

  void step(double seconds) {
    if (still) return;
    if (_wait > 0) {
      _wait -= seconds;
      return;
    }
    final by = seconds / 0.55;
    level = (level + (on ? by : -by)).clamp(0.0, 1.0);
  }
}
