import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/nature_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// What is written large over an occasion: its name, or a count of days, never more than a reminder.
typedef OccasionTitle = ({
  String over,
  List<String> lines,

  /// The number of yesterday and of today, in the user's digits: one rolls to the other.
  (String, String)? count,
  String under,

  /// The blessing on the Prophet, as one sign.
  bool blessing,
});

/// A photograph with the name of a day over it, and the verse small below.
class OccasionScene extends NatureScene {
  OccasionScene(
    super.look, {
    super.photo,
    super.shader,
    super.grain,
    this.title,
    this.direction = TextDirection.rtl,
    this.scale = 3,
  });

  /// Null where only the colours are asked for.
  final OccasionTitle? title;
  final TextDirection direction;
  final double scale;

  /// The title lies in the middle of this; the verse has its own place below.
  static const _middle = 150.0;
  static const _tall = 300.0;
  static const _wide = 300.0;

  static const _smallSize = 19.0, _lineSize = 64.0, _countSize = 94.0;
  static const _smallTall = 34.0, _countTall = 104.0, _signTall = 62.0;

  /// Around letters, for marks and shadows that reach over their box.
  static const _margin = 14.0;

  @override
  WordStyle get words {
    final own = super.words;
    return WordStyle(
      room: const Rect.fromLTWH(42, 392, 276, 146),
      ink: own.ink,
      heard: own.heard,
      largest: 28,
      leading: 0.95,
      shadow: own.shadow,
    );
  }

  /// One line, made smaller where it would be too wide.
  TextPainter _text(
    String text,
    double size, {
    FontWeight weight = FontWeight.w900,
    String family = AppFonts.ui,
    TextDirection? direction,
  }) {
    TextPainter lay(double size) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: size,
          height: 1.2,
          fontWeight: weight,
          color: const Color(0xFFF8F4EC),
          shadows: const [Shadow(color: Color(0xB3000000), blurRadius: 12)],
        ),
      ),
      textDirection: direction ?? this.direction,
      maxLines: 1,
    )..layout();
    final whole = lay(size);
    if (whole.width <= _wide) return whole;
    final smaller = lay(size * _wide / whole.width);
    whole.dispose();
    return smaller;
  }

  ui.Image? _still;
  List<_Column>? _columns;
  double _countTop = 0;

  /// All but the number, which moves.
  ui.Image _paintTitle(OccasionTitle title) {
    TextPainter small(String text) =>
        _text(text, _smallSize, weight: FontWeight.w700);
    final parts = <(TextPainter?, double)>[
      // A mark over the first letters needs room.
      if (title.over.isNotEmpty)
        (small(title.over), _smallTall + (title.lines.isEmpty ? 0 : 14)),
      for (final line in title.lines)
        if (_text(line, title.blessing ? 56 : _lineSize) case final text)
          (text, text.height * 0.88),
      // Its place only.
      if (title.count != null) (null, _countTall),
      if (title.blessing)
        (
          _text('\uFDFA', 44, weight: FontWeight.w400, family: AppFonts.quran),
          _signTall,
        ),
      if (title.under.isNotEmpty) (small(title.under), _smallTall),
    ];
    final whole = parts.fold(0.0, (sum, part) => sum + part.$2);
    return still(filmSize.width, _tall, scale, (canvas) {
      var top = math.max(30.0, _middle - whole / 2);
      for (final (text, tall) in parts) {
        if (text == null) {
          _countTop = top;
        } else {
          text
            ..paint(
              canvas,
              Offset(180 - text.width / 2, top + (tall - text.height) / 2),
            )
            ..dispose();
        }
        top += tall;
      }
    });
  }

  _Digit _digit(String text) {
    final painter = _text(text, _countSize, direction: TextDirection.ltr);
    final size = Size(
      painter.width + _margin * 2,
      painter.height + _margin * 2,
    );
    final digit = (
      image: still(
        size.width,
        size.height,
        scale,
        (canvas) => painter.paint(canvas, const Offset(_margin, _margin)),
      ),
      width: painter.width,
      size: size,
    );
    painter.dispose();
    return digit;
  }

  /// Each digit in its place, those that change with the one before; a number that grows shorter
  /// rolls as one.
  List<_Column> _layCount((String, String) count) {
    final (from, to) = count;
    final pairs = from.length == to.length
        ? [for (var i = 0; i < to.length; i++) (from[i], to[i])]
        : [(from, to)];
    final digits = [
      for (final (a, b) in pairs) (a == b ? null : _digit(a), _digit(b)),
    ];
    final wide = [
      for (final (a, b) in digits) math.max(a?.width ?? 0.0, b.width),
    ];
    var left = 180 - wide.fold(0.0, (sum, w) => sum + w) / 2;
    final columns = <_Column>[];
    for (final (i, (from, to)) in digits.indexed) {
      columns.add((from: from, to: to, middle: left + wide[i] / 2));
      left += wide[i];
    }
    return columns;
  }

  @override
  void paint(Canvas canvas, Moment now) {
    super.paint(canvas, now);
    // A quieter sky behind the title.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 360, _tall),
      vertical(0, _tall, const [Color(0x80000000), Color(0x00000000)]),
    );
  }

  @override
  void paintFront(Canvas canvas, Moment now) {
    super.paintFront(canvas, now);
    final title = this.title;
    final come = easeOut((now.t - 0.25) / 0.9);
    if (title == null || come <= 0) return;
    final image = _still ??= _paintTitle(title);
    final paint = Paint()
      ..color = Color.fromRGBO(0, 0, 0, come)
      ..filterQuality = FilterQuality.medium;
    void put(ui.Image image, Rect at) => canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      at,
      paint,
    );
    canvas
      ..save()
      ..translate(0, (1 - come) * 10);
    put(image, const Rect.fromLTWH(0, 0, 360, _tall));
    if (title.count case final count?) {
      final roll = ease((now.t - 1.2) / 0.9);
      canvas.clipRect(Rect.fromLTWH(0, _countTop, 360, _countTall));
      for (final (:from, :to, :middle) in _columns ??= _layCount(count)) {
        Rect at(_Digit digit, double shift) => Rect.fromCenter(
          center: Offset(middle, _countTop + _countTall * (0.56 + shift)),
          width: digit.size.width,
          height: digit.size.height,
        );
        if (from != null && roll < 1) put(from.image, at(from, -roll));
        put(to.image, at(to, from == null ? 0 : 1 - roll));
      }
    }
    canvas.restore();
  }

  @override
  void dispose() {
    _still?.dispose();
    for (final (:from, :to, middle: _) in _columns ?? const <_Column>[]) {
      from?.image.dispose();
      to.image.dispose();
    }
    super.dispose();
  }
}

typedef _Digit = ({ui.Image image, double width, Size size});
typedef _Column = ({_Digit? from, _Digit to, double middle});
