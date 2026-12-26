import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

/// The verse being recited, for the pages below to mark; null while nothing plays. Its number is
/// the one of the reading on the page.
class PlayingVerse extends InheritedWidget {
  const PlayingVerse({super.key, required this.verse, required super.child});

  final VerseRef? verse;

  static VerseRef? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayingVerse>()?.verse;

  /// The tint behind its words: plain colour, so they stay as easy to read.
  static Color tint(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return scheme.primary.withValues(
      alpha: scheme.brightness == Brightness.light ? 0.13 : 0.18,
    );
  }

  @override
  bool updateShouldNotify(PlayingVerse old) => old.verse != verse;
}

/// Marks the verse being recited on one printed line, as one band behind its words. [words] are
/// the line's words from right to left, each with its verse and its width; [gap] is the space
/// between two.
class PlayingBand extends StatelessWidget {
  const PlayingBand({
    super.key,
    required this.words,
    required this.gap,
    required this.height,
    required this.child,
  });

  final List<(VerseRef, double)> words;
  final double gap;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final verse = PlayingVerse.of(context);
    final first = words.indexWhere((w) => w.$1 == verse);
    if (verse == null || first < 0) return child;
    final last = words.lastIndexWhere((w) => w.$1 == verse);
    double before(int count) =>
        words.take(count).fold(0.0, (sum, w) => sum + w.$2 + gap);
    final tint = PlayingVerse.tint(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(verse),
      tween: Tween(begin: 0, end: 1),
      duration: context.motion(AppMotion.medium),
      curve: AppMotion.standard,
      builder: (context, shown, child) => CustomPaint(
        painter: _BandPainter(
          from: before(first) - gap / 2,
          to: before(last) + words[last].$2 + gap / 2,
          height: height,
          color: tint.withValues(alpha: tint.a * shown),
        ),
        child: child,
      ),
      child: child,
    );
  }
}

class _BandPainter extends CustomPainter {
  const _BandPainter({
    required this.from,
    required this.to,
    required this.height,
    required this.color,
  });

  /// From the line's right end.
  final double from;
  final double to;
  final double height;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromLTRBR(
      size.width - to,
      (size.height - height) / 2,
      size.width - from,
      (size.height + height) / 2,
      Radius.circular(height * 0.22),
    ),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_BandPainter old) =>
      old.from != from ||
      old.to != to ||
      old.height != height ||
      old.color != color;
}
