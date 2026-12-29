import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/home/domain/swing.dart';

/// Ramadan's street decorations hung across the Home sky: strings of coloured lights and paper
/// flags from side to side, and lanterns of brass and glass beside the headline.
///
/// They light up one after another at Maghrib. A tap lights a lantern or puts it out, a finger
/// swings it, scrolling the page stirs them all, and now and then a breeze does. Nothing is
/// redrawn while they hang still. A picture only: screen readers skip it.
class RamadanLights extends StatefulWidget {
  const RamadanLights({
    super.key,
    required this.lit,
    required this.date,
    this.haptics = const SystemHaptics(),
  });

  /// Whether it is dark enough for the lights: from Maghrib to sunrise.
  final bool lit;

  /// The headline's first line; the large lantern hangs beside it when there is room.
  final String date;
  final Haptics haptics;

  /// The room the strings and flags take below the status bar.
  static const garland = 84.0;

  /// Above this text scale the countdown needs the whole width.
  static const largestTextBesideLantern = 1.5;

  @override
  State<RamadanLights> createState() => _RamadanLightsState();
}

/// Where a lantern hangs: a share of the width from the side the text ends on, the drop of its
/// cord, and the width of its field.
class _Hook {
  const _Hook(this.shape, this.across, this.cord, this.width, this.period);

  final FanousShape shape;
  final double across;
  final double cord;
  final double width;
  final double period;
}

class _RamadanLightsState extends State<RamadanLights>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _hooks = [
    // The large one, beside the headline; the others hang above it.
    _Hook(FanousShape.classic, 0.17, 42, 92, 2.5),
    _Hook(FanousShape.star, 0.39, 1, 42, 1.6),
    _Hook(FanousShape.melon, 0.9, 3, 36, 1.5),
  ];

  late final _swings = [for (final h in _hooks) Swing(period: h.period)];
  late final _lamps = [for (final _ in _hooks) Lamp()];

  /// The two strings sway as one piece each; the bulbs come on along them.
  final _strings = [Swing(period: 2.9), Swing(period: 2.3)];
  final _bulbs = Lamp();

  late final Ticker _ticker = createTicker(_tick);
  final _frame = _Frame();
  final _art = _Art();
  Duration _last = Duration.zero;
  Timer? _breeze;
  ScrollPosition? _scroll;
  double _pixels = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll != _scroll) {
      _scroll?.removeListener(_onScroll);
      _scroll = scroll?..addListener(_onScroll);
      _pixels = scroll?.pixels ?? 0;
    }
    if (!_ready) {
      _ready = true;
      _light(widget.lit);
      _gust(0.5);
    }
    context.reduceMotion ? _rest() : _waitForBreeze();
  }

  @override
  void didUpdateWidget(RamadanLights old) {
    super.didUpdateWidget(old);
    if (old.lit != widget.lit) _light(widget.lit);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The graphics memory holding the pictures may be lost while the app is away.
      setState(_art.clear);
      if (!context.reduceMotion) _waitForBreeze();
    } else {
      _breeze?.cancel();
      _breeze = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll?.removeListener(_onScroll);
    _breeze?.cancel();
    _ticker.dispose();
    _frame.dispose();
    _art.clear();
    super.dispose();
  }

  /// Off the top of the screen, nothing needs to move.
  bool get _away {
    final box = context.findRenderObject();
    return box is RenderBox &&
        box.hasSize &&
        (_scroll?.pixels ?? 0) > box.size.height;
  }

  /// The lights along the strings first, then each lantern after the one before.
  void _light(bool on) {
    _bulbs.turn(on: on, after: 0.25);
    for (final (i, lamp) in _lamps.indexed) {
      lamp.turn(on: on, after: 0.5 + 0.35 * i);
    }
    _wake();
  }

  void _gust(double strength) {
    for (final (i, swing) in _swings.indexed) {
      swing.push(strength * (i.isEven ? 0.5 : 0.62));
    }
    for (final string in _strings) {
      string.push(strength * 0.8);
    }
    _wake();
  }

  void _waitForBreeze() {
    if (_breeze?.isActive ?? false) return;
    var side = -1;
    _breeze = Timer.periodic(AppMotion.breeze, (_) {
      if (!mounted || _away || !TickerMode.valuesOf(context).enabled) return;
      _gust(0.32 * side);
      side = -side;
    });
  }

  void _onScroll() {
    final pixels = _scroll!.pixels;
    final by = pixels - _pixels;
    _pixels = pixels;
    if (_away || context.reduceMotion || by == 0) return;
    // The page moves under them, and they lag behind.
    for (final (i, swing) in _swings.indexed) {
      swing.push((by * 0.011).clamp(-0.16, 0.16) * (i.isEven ? 1 : -1));
    }
    _wake();
  }

  void _toggle(int i) {
    widget.haptics.selection();
    _lamps[i].turn(on: !_lamps[i].on);
    _swings[i].push(0.9);
    _strings[i % 2].push(0.5);
    _wake();
  }

  void _wake() {
    if (context.reduceMotion) return _rest();
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  /// Everything where it ends, with no motion on the way.
  void _rest() {
    _breeze?.cancel();
    _ticker.stop();
    for (final swing in [..._swings, ..._strings]) {
      swing.hold(0);
    }
    for (final lamp in [..._lamps, _bulbs]) {
      lamp.finish();
    }
    _frame.next();
  }

  void _tick(Duration elapsed) {
    // After a pause, go on from where it was.
    final seconds = math.min(
      (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond,
      0.05,
    );
    _last = elapsed;
    var still = true;
    for (final (i, swing) in [..._swings, ..._strings].indexed) {
      if (i != _held) swing.step(seconds);
      still = still && swing.still;
    }
    for (final lamp in [..._lamps, _bulbs]) {
      lamp.step(seconds);
      still = still && lamp.still;
    }
    _frame.next();
    if (still || _away) _ticker.stop();
  }

  int? _held;

  /// Whether the date leaves the large lantern its place.
  bool _roomBeside(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler.scale(10) > RamadanLights.largestTextBesideLantern * 10) {
      return false;
    }
    final date = TextPainter(
      text: TextSpan(
        text: widget.date,
        style: const TextStyle(
          fontFamily: AppFonts.ui,
          fontSize: AppTextSize.meta,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout();
    final taken = date.width + AppSpacing.xl;
    date.dispose();
    final large = _hooks.first;
    return taken <= width * (1 - large.across) - large.width / 2;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final beside = _roomBeside(context, constraints.maxWidth);
          final painter = _LightsPainter(
            frame: _frame,
            art: _art,
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
            top: top,
            rtl: rtl,
            hooks: _hooks,
            beside: beside,
            swings: _swings,
            lamps: _lamps,
            strings: _strings,
            bulbs: _bulbs,
          );
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(child: CustomPaint(painter: painter)),
              ),
              for (final (i, hook) in _hooks.indexed)
                if (i > 0 || beside)
                  Positioned.fromRect(
                    rect: painter.bodyOf(hook, size),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _toggle(i),
                      onHorizontalDragUpdate: context.reduceMotion
                          ? null
                          : (details) {
                              _held = i;
                              final long =
                                  hook.cord +
                                  hook.width * Fanous.flame.dy / 100;
                              _swings[i].hold(
                                _swings[i].angle - details.delta.dx / long,
                              );
                              _wake();
                            },
                      onHorizontalDragEnd: (details) {
                        _held = null;
                        _swings[i].push(-(details.primaryVelocity ?? 0) / 260);
                        _wake();
                      },
                      onHorizontalDragCancel: () => _held = null,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Frame extends ChangeNotifier {
  void next() => notifyListeners();
}

/// The lanterns and one light, drawn once each and kept as images: moving them is then only
/// moving pictures.
class _Art {
  final _images = <(FanousShape?, bool, double), ui.Image>{};
  double _ratio = 0;

  /// Half the glow image's side, in its own pixels.
  static const glowRadius = 64.0;

  ui.Image lantern(FanousShape shape, bool lit, double width, double ratio) =>
      _of((shape, lit, width), ratio, () {
        final scale = width / Fanous.size.width * ratio;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..scale(scale)
          ..translate(Fanous.size.width / 2, 0);
        Fanous.paint(canvas, shape, light: lit ? 1 : 0);
        return (
          recorder.endRecording(),
          (Fanous.size.width * scale).ceil(),
          (Fanous.size.height * scale).ceil(),
        );
      });

  ui.Image glow(double ratio) => _of((null, true, 0), ratio, () {
    final recorder = ui.PictureRecorder();
    Fanous.paintGlow(
      Canvas(recorder),
      const Offset(glowRadius, glowRadius),
      glowRadius,
      color: Colors.white,
    );
    return (
      recorder.endRecording(),
      (glowRadius * 2).ceil(),
      (glowRadius * 2).ceil(),
    );
  });

  ui.Image _of(
    (FanousShape?, bool, double) key,
    double ratio,
    (ui.Picture, int, int) Function() draw,
  ) {
    if (ratio != _ratio) clear();
    _ratio = ratio;
    return _images.putIfAbsent(key, () {
      final (picture, w, h) = draw();
      final image = picture.toImageSync(w, h);
      picture.dispose();
      return image;
    });
  }

  void clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
  }
}

class _LightsPainter extends CustomPainter {
  _LightsPainter({
    required _Frame frame,
    required this.art,
    required this.pixelRatio,
    required this.top,
    required this.rtl,
    required this.hooks,
    required this.beside,
    required this.swings,
    required this.lamps,
    required this.strings,
    required this.bulbs,
  }) : super(repaint: frame);

  final _Art art;
  final double pixelRatio;
  final double top;
  final bool rtl;
  final List<_Hook> hooks;

  /// Whether the first, large lantern is there.
  final bool beside;
  final List<Swing> swings;
  final List<Lamp> lamps;
  final List<Swing> strings;
  final Lamp bulbs;

  static const _colors = [
    Fanous.amber,
    Color(0xFFE8475A),
    Color(0xFF2FBF86),
    Color(0xFF5B92F0),
  ];
  static const _paper = [
    (Color(0xFFD83A46), Color(0xFFA9222F)),
    (Color(0xFFF2B544), Color(0xFFCC8C22)),
    (Color(0xFF1F9A6B), Color(0xFF11724C)),
    (Color(0xFFF5E9CF), Color(0xFFD8C69C)),
    (Color(0xFF3A6FCC), Color(0xFF244F9C)),
  ];

  double _x(double across, double w) => rtl ? w * across : w * (1 - across);

  /// How low the front string hangs at [t] of the way across.
  double _front(double t) => top - 2 + 26 * 4 * t * (1 - t);

  double _back(double t) => top - 14 + 62 * 4 * t * (1 - t) * (1.12 - 0.3 * t);

  Rect bodyOf(_Hook hook, Size size) {
    final x = _x(
      hook.across,
      size.width,
    ).clamp(hook.width * 0.5, size.width - hook.width * 0.5);
    final y = _front(x / size.width) + hook.cord;
    return Rect.fromLTWH(
      x - hook.width / 2,
      y,
      hook.width,
      hook.width * Fanous.size.height / 100,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _string(canvas, size, strings[1], _back, flags: false);
    for (final (i, hook) in hooks.indexed) {
      if (i == 0 && !beside) continue;
      _lantern(canvas, size, hook, swings[i].angle, lamps[i].level);
    }
    _string(canvas, size, strings[0], _front, flags: true);
  }

  void _glow(Canvas canvas, Offset c, double radius, Color color, double by) {
    if (by <= 0) return;
    const r = _Art.glowRadius;
    canvas.drawImageRect(
      art.glow(pixelRatio),
      const Rect.fromLTWH(0, 0, r * 2, r * 2),
      Rect.fromCircle(center: c, radius: radius),
      Paint()
        ..filterQuality = FilterQuality.low
        ..colorFilter = ColorFilter.mode(
          color.withValues(alpha: by.clamp(0, 1)),
          BlendMode.modulate,
        ),
    );
  }

  void _lantern(
    Canvas canvas,
    Size size,
    _Hook hook,
    double angle,
    double light,
  ) {
    final body = bodyOf(hook, size);
    final from = Offset(body.center.dx, _front(body.center.dx / size.width));
    canvas
      ..save()
      ..translate(from.dx, from.dy)
      ..rotate(angle)
      ..drawLine(
        Offset.zero,
        Offset(0, hook.cord + 2),
        Paint()
          ..color = const Color(0xFFE3BE74)
          ..strokeWidth = 1.2,
      );
    final scale = hook.width / 100;
    _glow(
      canvas,
      Offset(0, hook.cord + Fanous.flame.dy * scale),
      hook.width * 1.15,
      Fanous.amber,
      light,
    );
    final rect = Rect.fromLTWH(
      -hook.width / 2,
      hook.cord,
      hook.width,
      Fanous.size.height * scale,
    );
    void body0(bool lit, double alpha) {
      final image = art.lantern(hook.shape, lit, hook.width, pixelRatio);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width * 1.0, image.height * 1.0),
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }

    if (light < 1) body0(false, 1);
    if (light > 0) body0(true, light);
    canvas.restore();
  }

  void _string(
    Canvas canvas,
    Size size,
    Swing swing,
    double Function(double) sag, {
    required bool flags,
  }) {
    final w = size.width;
    // The middle of the string moves most, its ends not at all.
    Offset at(double t) => Offset(
      w * t + swing.angle * 26 * math.sin(math.pi * t),
      sag(t) + swing.angle.abs() * 10 * math.sin(math.pi * t),
    );
    final cord = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= 24; i++) {
      final p = at(i / 24);
      cord.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xB3E9D3A2),
    );
    if (flags) {
      final count = (w / 26).round();
      for (var i = 0; i < count; i++) {
        _flag(canvas, at((i + 0.12) / count), at((i + 0.88) / count), i, swing);
      }
      return;
    }
    final count = (w / 30).round();
    for (var i = 1; i < count; i++) {
      // They come on along the string, not all at once.
      final t = i / count;
      final light = (bulbs.level * 2.2 - t * 1.2).clamp(0.0, 1.0);
      _bulb(canvas, at(t), _colors[i % _colors.length], light);
    }
  }

  /// A paper flag, cut to a point, in two tones as if folded, with a small hole of light.
  void _flag(Canvas canvas, Offset a, Offset b, int i, Swing swing) {
    final (light, dark) = _paper[i % _paper.length];
    final m = (a + b) / 2;
    final tip = m + Offset(swing.angle * 16 + math.sin(i * 1.7), 21);
    canvas
      ..drawPath(Path()..addPolygon([a, m, tip], true), Paint()..color = light)
      ..drawPath(Path()..addPolygon([m, b, tip], true), Paint()..color = dark)
      ..drawPath(
        Path()..addPolygon([
          m + const Offset(0, 3.4),
          m + const Offset(2.6, 6.8),
          m + const Offset(0, 10.2),
          m + const Offset(-2.6, 6.8),
        ], true),
        Paint()..color = const Color(0x8CFFF6DC),
      );
  }

  void _bulb(Canvas canvas, Offset p, Color color, double light) {
    final c = p + const Offset(0, 6.5);
    _glow(canvas, c, 17, color, light);
    canvas
      ..drawRect(
        Rect.fromCenter(center: p + const Offset(0, 1.5), width: 3, height: 4),
        Paint()..color = const Color(0xFF6B4A1C),
      )
      ..drawOval(
        Rect.fromCenter(center: c, width: 6, height: 8),
        Paint()
          ..color = Color.lerp(
            Color.lerp(color, const Color(0xFF1A2233), 0.3),
            Color.lerp(color, Colors.white, 0.45),
            light,
          )!,
      )
      ..drawCircle(
        c + const Offset(-1.1, -1.6),
        0.9,
        Paint()..color = const Color(0xB3FFFFFF),
      );
  }

  @override
  bool shouldRepaint(_LightsPainter old) =>
      old.pixelRatio != pixelRatio ||
      old.top != top ||
      old.rtl != rtl ||
      old.beside != beside;
}
