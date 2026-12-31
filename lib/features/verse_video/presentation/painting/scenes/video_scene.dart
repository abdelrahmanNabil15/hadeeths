import 'package:flutter/painting.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// One moment of a film.
class Moment {
  const Moment(this.t, this.voice, this.timeline);

  /// Seconds from the start.
  final double t;

  /// How loud the reciter is now, 0 to 1.
  final double voice;
  final VerseTimeline timeline;

  double get progress => (t / timeline.duration).clamp(0.0, 1.0);
}

/// A style's picture. What it draws depends on the moment alone, so the film saved is exactly the
/// one seen; what it keeps are pictures made once.
abstract class VideoScene {
  WordStyle get words;

  /// Two colours, for the studio's page and while the film is not ready.
  (Color, Color) get mood;

  Color get footer => const Color(0xFFFFE9C4);

  /// Behind the words.
  void paint(Canvas canvas, Moment now);

  /// The words; a scene where they do more than appear draws them itself.
  void paintWords(Canvas canvas, Moment now, WordLayer layer) =>
      layer.paint(canvas, now.t);

  /// Over the words.
  void paintFront(Canvas canvas, Moment now) {}

  void dispose() {}
}
