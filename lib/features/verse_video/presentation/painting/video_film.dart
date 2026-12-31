import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/app_mark.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/air_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/light_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/nature_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/occasion_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/ornament_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/page_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/script_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/sky_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/water_scenes.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_assets.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// The words at the foot of the film.
typedef FilmLabels = ({String reference, String app, TextDirection direction});

VideoScene _sceneOf(
  VideoLook look,
  VideoAssets assets, {
  required bool small,
  OccasionTitle? title,
  TextDirection direction = TextDirection.rtl,
  double scale = 3,
}) => switch (look.style) {
  VideoStyle.stars => StarsScene(),
  VideoStyle.sea => SeaScene(),
  VideoStyle.window => WindowScene(),
  VideoStyle.rosette => RosetteScene(),
  VideoStyle.day => DayScene(),
  VideoStyle.aurora => AuroraScene(),
  VideoStyle.lanterns => LanternsScene(),
  VideoStyle.rain => RainScene(),
  VideoStyle.moon => MoonScene(),
  VideoStyle.silk => SilkScene(),
  VideoStyle.goldDust => GoldDustScene(),
  VideoStyle.ripples => RipplesScene(),
  VideoStyle.clouds => CloudsScene(),
  VideoStyle.fireflies => FirefliesScene(),
  VideoStyle.snow => SnowScene(),
  VideoStyle.petals => PetalsScene(),
  VideoStyle.skyLanterns => SkyLanternsScene(),
  VideoStyle.galaxy => GalaxyScene(),
  VideoStyle.glass => GlassScene(),
  VideoStyle.gradient => GradientScene(),
  VideoStyle.journey => JourneyScene(),
  VideoStyle.manuscript => ManuscriptScene(),
  VideoStyle.goldLeaf => GoldLeafScene(),
  VideoStyle.oneWord => OneWordScene(),
  VideoStyle.carved => CarvedScene(),
  VideoStyle.nightInk => NightInkScene(),
  VideoStyle.minimal => MinimalScene(),
  VideoStyle.neon => NeonScene(),
  VideoStyle.emerald => EmeraldScene(),
  VideoStyle.sand => SandScene(),
  VideoStyle.ramadan ||
  VideoStyle.friday ||
  VideoStyle.lastTen ||
  VideoStyle.eidFitr => OccasionScene(
    look,
    photo: assets.photo(look.style, small: small),
    shader: assets.shader(),
    grain: assets.grain,
    title: title,
    direction: direction,
    scale: scale,
  ),
  _ => NatureScene(
    look,
    photo: assets.photo(look.style, small: small),
    shader: assets.shader(),
    grain: assets.grain,
  ),
};

/// One verse film, from first frame to last: what is on the screen and what is saved are both drawn
/// by [paint]. It keeps pictures of its own: call [dispose].
class VideoFilm {
  VideoFilm({
    required this.look,
    required this.timeline,
    required this.labels,
    required WordScript script,
    required VideoAssets assets,
    this.loudness,
    OccasionTitle? title,
    double scale = 3,
    bool small = false,
  }) : _scene = _sceneOf(
         look,
         assets,
         small: small,
         title: title,
         direction: labels.direction,
         scale: scale,
       ) {
    _layer = WordLayer(
      timeline: timeline,
      script: script,
      style: _scene.words,
      scale: scale,
    );
  }

  final VideoLook look;
  final VerseTimeline timeline;
  final FilmLabels labels;

  /// The voice's, [VerseVoice.loudnessRate] times a second; without one it is made up from the
  /// words.
  final List<double>? loudness;
  final VideoScene _scene;
  late final WordLayer _layer;
  ui.Image? _foot;

  double get duration => timeline.duration;

  /// When the first page is all on the screen: the frame a still card shows.
  double get poster {
    final page = timeline.pages.first;
    final last = page.words.last;
    return timeline.pages.length == 1
        ? last.to + 1
        : math.min(last.to + 1, page.to - 0.3);
  }

  double _voiceAt(double t) {
    final heard = loudness;
    if (heard != null && heard.isNotEmpty) {
      final x = t * VerseVoice.loudnessRate;
      final i = x.floor();
      double at(int i) => i < 0 || i >= heard.length ? 0 : heard[i];
      return mix(at(i), at(i + 1), x - i);
    }
    var most = 0.0;
    for (final word in timeline.pages[timeline.pageAt(t)].words) {
      final p = (t - word.from) / (word.to - word.from + 0.001);
      if (p < -0.3 || p > 1.4 || word.isNumber) continue;
      final rise = clamp01((p + 0.3) / 0.5) * clamp01((1.4 - p) / 0.6);
      if (rise > most) most = rise;
    }
    return ease(most) * 0.85;
  }

  static const _fadeIn = 0.45;
  static const _fadeOut = 0.6;

  /// Draws the moment [t] on a canvas [size] large.
  void paint(Canvas canvas, Size size, double t) {
    final now = Moment(t, _voiceAt(t), timeline);
    canvas
      ..save()
      ..scale(size.width / filmSize.width, size.height / filmSize.height)
      ..clipRect(filmRect);
    _scene.paint(canvas, now);
    _scene.paintWords(canvas, now, _layer);
    _scene.paintFront(canvas, now);
    _paintFoot(canvas, ease((t - 0.2) / 0.9));
    final dark = [
      1 - t / _fadeIn,
      (t - duration + _fadeOut) / _fadeOut,
    ].reduce((a, b) => a > b ? a : b);
    if (dark > 0) {
      canvas.drawRect(
        filmRect,
        Paint()..color = Color.fromRGBO(0, 0, 0, ease(dark)),
      );
    }
    canvas.restore();
  }

  static const _footTall = 48.0;

  void _paintFoot(Canvas canvas, double alpha) {
    if (alpha <= 0) return;
    final foot = _foot ??= still(360, _footTall, _layer.scale, (canvas) {
      TextPainter line(String text, double size, double alpha, double room) =>
          TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: _scene.footer.withValues(alpha: alpha),
              ),
            ),
            textDirection: labels.direction,
            maxLines: 1,
            ellipsis: '…',
          )..layout(maxWidth: room);

      final reference = line(labels.reference, 13, 1, 320);
      reference
        ..paint(canvas, Offset(180 - reference.width / 2, 0))
        ..dispose();
      // The app's icon before its name, as the name is read.
      const mark = 17.0, gap = 6.0;
      final app = line(labels.app, 12, 0.9, 290);
      final left = 180 - (mark + gap + app.width) / 2;
      final rtl = labels.direction == TextDirection.rtl;
      final middle = 24 + app.height / 2;
      app.paint(canvas, Offset(rtl ? left : left + mark + gap, 24));
      AppMark.paint(
        canvas,
        Rect.fromCenter(
          center: Offset(
            rtl ? left + app.width + gap + mark / 2 : left + mark / 2,
            middle,
          ),
          width: mark,
          height: mark,
        ),
      );
      app.dispose();
    });
    final band = look.frameUsed == VideoFrame.band;
    canvas.drawImageRect(
      foot,
      Rect.fromLTWH(0, 0, foot.width.toDouble(), foot.height.toDouble()),
      Rect.fromLTWH(0, band ? 440 : 566, 360, _footTall),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, alpha)
        ..filterQuality = FilterQuality.medium,
    );
  }

  /// The moment [t] as RGBA bytes.
  Future<Uint8List> frame(double t, int width, int height) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()), t);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    try {
      final bytes = await image.toByteData();
      return bytes!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  void dispose() {
    _scene.dispose();
    _layer.dispose();
    _foot?.dispose();
  }

  /// The two colours of a style's page.
  static (Color, Color) moodOf(VideoStyle style) {
    final shot = NatureShot.all[style.picture];
    if (shot != null) return shot.mood;
    return _sceneOf(
      VideoLook(style: style),
      VideoAssets.none,
      small: true,
    ).mood;
  }
}

/// A film on the screen, at the moment [time] says.
class FilmPainter extends CustomPainter {
  FilmPainter(this.film, this.time) : super(repaint: time);

  final VideoFilm film;
  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) => film.paint(canvas, size, time.value);

  @override
  bool shouldRepaint(FilmPainter old) => old.film != film || old.time != time;
}
