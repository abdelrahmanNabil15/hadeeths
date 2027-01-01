import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_film.dart';

/// Plays a film over and over: silently, or from the start each time [run] changes, beside its
/// recitation. Draws 30 times a second at most, and nothing while it cannot be seen.
class FilmStage extends StatefulWidget {
  const FilmStage({
    super.key,
    required this.film,
    this.run = 0,
    this.still = false,
  });

  final VideoFilm film;

  /// Another number starts the film again.
  final int run;

  /// Holds the picture, as while the film is being saved.
  final bool still;

  @override
  State<FilmStage> createState() => _FilmStageState();
}

class _FilmStageState extends State<FilmStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _time = ValueNotifier<double>(0);

  /// The film's moment when the ticker last started.
  double _from = 0;

  static const _step = 1 / 30;

  void _tick(Duration elapsed) {
    final t = _from + elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final at = t % widget.film.duration;
    if ((at - _time.value).abs() >= _step * 0.9) _time.value = at;
  }

  void _start(double from) {
    _ticker.stop();
    _from = from;
    _time.value = from;
    final moves = !widget.still && (!context.reduceMotion || widget.run > 0);
    if (moves) {
      _ticker.start();
    } else if (!widget.still) {
      _time.value = widget.film.poster;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The words are on their way at once: the film's own quiet beginning is skipped.
    if (!_ticker.isActive) _start(_skip);
  }

  static const _skip = 0.6;

  @override
  void didUpdateWidget(FilmStage old) {
    super.didUpdateWidget(old);
    if (old.run != widget.run) {
      _start(0);
    } else if (old.film.timeline != widget.film.timeline) {
      _start(_skip);
    } else if (old.still != widget.still) {
      _start(_time.value);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: FilmPainter(widget.film, _time),
      isComplex: true,
      willChange: true,
      child: const SizedBox.expand(),
    ),
  );
}

/// One picture of a film, for a card that waits its turn. The film is made to draw it and let go
/// at once.
class FilmPoster extends CustomPainter {
  const FilmPoster({required this.id, required this.build});

  /// Changes when the picture would.
  final Object id;
  final VideoFilm Function() build;

  @override
  void paint(Canvas canvas, Size size) {
    final film = build();
    film
      ..paint(canvas, size, film.poster)
      ..dispose();
  }

  @override
  bool shouldRepaint(FilmPoster old) => old.id != id;
}
