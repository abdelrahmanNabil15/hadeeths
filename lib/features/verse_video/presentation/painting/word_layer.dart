import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_line_page.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';

/// How a word comes onto the screen.
enum WordEntrance { fade, rise, sweep, settle }

/// Where a style's words stand and what they look like.
class WordStyle {
  const WordStyle({
    required this.room,
    required this.ink,
    required this.heard,
    this.largest = 38,
    this.entrance = WordEntrance.fade,
    this.shadow,
    this.leading = 1,
  });

  final Rect room;
  final Color ink;

  /// The colour of the word being said.
  final Color heard;
  final double largest;
  final WordEntrance entrance;

  /// Behind the words, for ones on a picture.
  final Shadow? shadow;

  /// Against the font's own space between lines.
  final double leading;
}

/// The words' own script: the font of the reading, or the one chosen.
class WordScript {
  const WordScript(this.font, this.riwaya, {this.mushafWords = true});

  final VideoFont font;
  final QuranRiwaya riwaya;

  /// Whether the words are from the mushaf's lines, which its own font sets.
  final bool mushafWords;

  bool get _mushaf => riwaya == QuranRiwaya.hafs && mushafWords;

  TextStyle style(double size, Color color) => TextStyle(
    fontFamily: _mushaf ? mushafFontFamily : AppFonts.quran,
    fontSize: size,
    color: color,
  ).forRiwaya(riwaya);

  /// The mushaf font draws the digits inside their ornament; the other has a sign for it.
  (String, TextStyle) number(int verse, double size, Color color) => _mushaf
      ? (arabicIndicDigits(verse), style(size, color))
      : (
          '\u06DD${arabicIndicDigits(verse)}',
          TextStyle(
            fontFamily: AppFonts.quran,
            fontSize: size * 0.9,
            color: color,
          ),
        );

  /// From one line to the next, for letters of size 1.
  double get line => _mushaf ? 1.9 : 2.15;
}

/// A word in its place. Drawn from a picture made once, so a frame costs next to nothing.
class PlacedWord {
  PlacedWord._(
    this.word,
    this._ink,
    this._heard,
    this.at,
    this.line,
    this._scale,
  );

  final VideoWord word;
  final TextPainter _ink;
  final TextPainter _heard;

  /// The middle of the word, on its line.
  final Offset at;
  final int line;
  final double _scale;

  /// Room for marks and shadows that reach over the word's own box.
  static const _margin = 14.0;

  double get width => _ink.width;
  double get height => _ink.height;

  ui.Image? _inkImage;
  ui.Image? _heardImage;

  Offset get _corner => Offset(-width / 2, -height / 2);

  ui.Image _draw(TextPainter painter) => still(
    width + _margin * 2,
    height + _margin * 2,
    _scale,
    (canvas) => painter.paint(canvas, const Offset(_margin, _margin)),
  );

  /// Draws the word [alpha] strong, [heard] of it in the colour of the word being said.
  void paint(
    Canvas canvas, {
    double alpha = 1,
    double heard = 0,
    Offset shift = Offset.zero,
    double scale = 1,
    double shown = 1,
  }) {
    if (alpha <= 0.003 || shown <= 0) return;
    final centre = at + shift;
    final box = Rect.fromCenter(
      center: centre,
      width: (width + _margin * 2) * scale,
      height: (height + _margin * 2) * scale,
    );
    // Written from the right, as a pen would.
    final part = clamp01(shown);
    void put(ui.Image image, double strength) {
      if (strength <= 0.003) return;
      final w = image.width.toDouble(), h = image.height.toDouble();
      canvas.drawImageRect(
        image,
        Rect.fromLTRB(w * (1 - part), 0, w, h),
        Rect.fromLTRB(
          box.right - box.width * part,
          box.top,
          box.right,
          box.bottom,
        ),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, clamp01(strength))
          ..filterQuality = FilterQuality.medium,
      );
    }

    put(_inkImage ??= _draw(_ink), alpha);
    if (heard > 0) put(_heardImage ??= _draw(_heard), alpha * heard);
  }

  /// Draws the word itself, sharp however near the camera comes.
  void paintSharp(Canvas canvas, {bool heard = false}) =>
      (heard ? _heard : _ink).paint(canvas, at + _corner);

  void dispose() {
    _ink.dispose();
    _heard.dispose();
    _inkImage?.dispose();
    _heardImage?.dispose();
  }
}

/// Lays out the pages of a timeline, each when it is first shown.
class WordLayer {
  WordLayer({
    required this.timeline,
    required this.script,
    required this.style,
    required this.scale,
  });

  final VerseTimeline timeline;
  final WordScript script;
  final WordStyle style;

  /// Device pixels in one of the film's.
  final double scale;

  final _pages = <int, List<PlacedWord>>{};

  List<PlacedWord> page(int page) => _pages[page] ??= place(
    timeline.pages[page].words,
    style.room,
    largest: style.largest,
  );

  /// Words set from the right in centred lines about as long as each other, as large as fits.
  List<PlacedWord> place(
    List<VideoWord> words,
    Rect room, {
    required double largest,
    double smallest = 13,
    double? pixels,
  }) {
    TextPainter painter(VideoWord word, double size, Color color) {
      final (text, base) = word.isNumber
          ? script.number(word.verse, size, color)
          : (word.text, script.style(size, color));
      return TextPainter(
        text: TextSpan(
          text: text,
          style: base.copyWith(shadows: [?style.shadow]),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
    }

    // Widths grow with the size, so one measure is enough.
    const measure = 40.0;
    final widths = <double>[];
    for (final word in words) {
      final one = painter(word, measure, style.ink);
      widths.add(one.width / measure);
      one.dispose();
    }
    const gap = 0.27;
    List<List<int>> wrap(double width) {
      final lines = <List<int>>[[]];
      var used = 0.0;
      for (var i = 0; i < words.length; i++) {
        final next = used + (lines.last.isEmpty ? 0 : gap) + widths[i];
        // A verse's number stays with its last word.
        final tie = i + 1 < words.length && words[i + 1].isNumber
            ? gap + widths[i + 1]
            : 0;
        if (lines.last.isNotEmpty && !words[i].isNumber && next + tie > width) {
          lines.add([i]);
          used = widths[i];
        } else {
          lines.last.add(i);
          used = next;
        }
      }
      return lines;
    }

    double length(List<int> line) =>
        line.fold(0.0, (sum, i) => sum + widths[i]) + gap * (line.length - 1);
    double widest(List<List<int>> lines) => lines.map(length).reduce(math.max);

    final leading = script.line * style.leading;
    var size = largest;
    var lines = wrap(room.width / size);
    while (size > smallest &&
        (lines.length * leading * size > room.height ||
            widest(lines) * size > room.width)) {
      size -= 1;
      lines = wrap(room.width / size);
    }
    // The narrowest lines that are as few, so that the last is not one word.
    for (var width = room.width; width > 60; width -= 6) {
      final narrower = wrap(width / size);
      if (narrower.length > lines.length ||
          widest(narrower) * size > room.width) {
        break;
      }
      lines = narrower;
    }

    final placed = <PlacedWord>[];
    for (final (row, line) in lines.indexed) {
      final y =
          room.center.dy + (row - (lines.length - 1) / 2) * size * leading;
      var right = room.center.dx + length(line) * size / 2;
      for (final i in line) {
        final width = widths[i] * size;
        placed.add(
          PlacedWord._(
            words[i],
            painter(words[i], size, style.ink),
            painter(words[i], size, style.heard),
            Offset(right - width / 2, y),
            row,
            pixels ?? scale,
          ),
        );
        right -= width + gap * size;
      }
    }
    return placed;
  }

  /// Draws the page on the screen at [t], each word as the reciter comes to it, and the one before
  /// it on its way out.
  void paint(Canvas canvas, double t) {
    final now = timeline.pageAt(t);
    final last = now == timeline.pages.length - 1;
    final leaving = last
        ? 0.0
        : ease((t - timeline.pages[now].to + 0.28) / 0.28);
    for (final placed in page(now)) {
      final word = placed.word;
      final alpha = ease((t - word.from + 0.12) / 0.45) * (1 - leaving);
      if (alpha <= 0) continue;
      final heard = heardAt(word, t);
      switch (style.entrance) {
        case WordEntrance.fade:
          placed.paint(canvas, alpha: alpha, heard: heard);
        case WordEntrance.rise:
          final p = easeOut((t - word.from + 0.15) / 0.9);
          placed.paint(
            canvas,
            alpha: alpha,
            heard: heard,
            shift: Offset(0, (1 - p) * 26),
          );
        case WordEntrance.sweep:
          placed.paint(
            canvas,
            alpha: 1 - leaving,
            heard: heard,
            shown: written(word, t),
          );
        case WordEntrance.settle:
          final p = easeOut((t - word.from + 0.12) / 0.7);
          placed.paint(
            canvas,
            alpha: alpha,
            heard: heard,
            scale: mix(1.22, 1, p),
          );
      }
    }
  }

  /// How much of [word] the pen has written. It is done well before the word is said, so that a stop
  /// sign at its end is seen before the page turns.
  static double written(VideoWord word, double t) =>
      (t - word.from + 0.12) /
      math.max(0.25, math.min(0.7, (word.to - word.from) * 0.5));

  static double heardAt(VideoWord word, double t) => word.isNumber
      ? 0
      : ease((t - word.from + 0.1) / 0.3) * (1 - ease((t - word.to) / 0.7));

  void dispose() {
    for (final page in _pages.values) {
      for (final word in page) {
        word.dispose();
      }
    }
    _pages.clear();
  }
}
