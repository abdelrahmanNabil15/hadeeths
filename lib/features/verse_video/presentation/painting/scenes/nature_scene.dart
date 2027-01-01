import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/afloat.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/video_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

/// What moves in a photograph, and where.
class NatureShot {
  const NatureShot({
    required this.horizon,
    required this.mood,
    this.drift = 0.03,
    this.sway = 0,
    this.water = false,
    this.stars = false,
    this.focus = 0.5,
    this.approach = true,
    this.afloat = Afloat.nothing,
    this.words = middle,
  });

  /// From the top, 0 to 1.
  final double horizon;
  final double drift;
  final double sway;
  final bool water;
  final bool stars;
  final double focus;

  /// Whether the camera goes in, or out.
  final bool approach;
  final Afloat afloat;

  /// Where the words lie, clear of what the photograph is of.
  final Rect words;

  static const middle = Rect.fromLTWH(24, 210, 312, 320);
  static const above = Rect.fromLTWH(24, 48, 312, 184);
  static const below = Rect.fromLTWH(24, 345, 312, 200);
  final (Color, Color) mood;

  static const all = <VideoStyle, NatureShot>{
    VideoStyle.field: NatureShot(
      horizon: 0.5,
      sway: 0.004,
      mood: (Color(0xFF6B4A2A), Color(0xFF2E2114)),
    ),
    VideoStyle.milkyWay: NatureShot(
      horizon: 0.61,
      drift: 0,
      sway: 0.002,
      water: true,
      stars: true,
      mood: (Color(0xFF141C46), Color(0xFF05081A)),
    ),
    VideoStyle.loneTree: NatureShot(
      horizon: 0.6,
      drift: 0.012,
      sway: 0.003,
      approach: false,
      words: NatureShot.below,
      mood: (Color(0xFF46605F), Color(0xFF14201F)),
    ),
    VideoStyle.valley: NatureShot(
      horizon: 0.34,
      drift: 0.02,
      sway: 0.0012,
      mood: (Color(0xFF3F5A44), Color(0xFF101C12)),
    ),
    VideoStyle.sunset: NatureShot(
      horizon: 0.5,
      sway: 0.004,
      water: true,
      approach: false,
      mood: (Color(0xFF8A3520), Color(0xFF2A0F14)),
    ),
    VideoStyle.dunes: NatureShot(
      horizon: 0.5,
      drift: 0.02,
      mood: (Color(0xFF9A6636), Color(0xFF3B2414)),
    ),
    VideoStyle.waves: NatureShot(
      horizon: 0.5,
      sway: 0.004,
      water: true,
      mood: (Color(0xFF34506A), Color(0xFF0B1520)),
    ),
    VideoStyle.forest: NatureShot(
      horizon: 0.46,
      drift: 0.02,
      sway: 0.001,
      approach: false,
      mood: (Color(0xFF35505C), Color(0xFF0B161B)),
    ),
    VideoStyle.peaks: NatureShot(
      horizon: 0.36,
      drift: 0.02,
      mood: (Color(0xFF5A5A86), Color(0xFF141A33)),
    ),
    VideoStyle.meadow: NatureShot(
      horizon: 0.52,
      sway: 0.004,
      approach: false,
      mood: (Color(0xFF2F4A7A), Color(0xFF0D1626)),
    ),
    VideoStyle.waterfall: NatureShot(
      horizon: 0.66,
      drift: 0,
      sway: 0.003,
      water: true,
      mood: (Color(0xFF2E4A3A), Color(0xFF0A1610)),
    ),
    VideoStyle.palms: NatureShot(
      horizon: 0.52,
      drift: 0.008,
      sway: 0.003,
      water: true,
      approach: false,
      mood: (Color(0xFF8A6A7C), Color(0xFF2B2136)),
    ),
    VideoStyle.blossom: NatureShot(
      horizon: 0.58,
      drift: 0,
      sway: 0.0025,
      water: true,
      afloat: Afloat.petals,
      mood: (Color(0xFF8A6A82), Color(0xFF2A2030)),
    ),
    VideoStyle.autumn: NatureShot(
      horizon: 0.55,
      drift: 0,
      afloat: Afloat.leaves,
      approach: true,
      mood: (Color(0xFF8A4A1C), Color(0xFF2A150A)),
    ),
    VideoStyle.lavender: NatureShot(
      horizon: 0.38,
      drift: 0.02,
      sway: 0.003,
      words: NatureShot.above,
      mood: (Color(0xFF8A4F6E), Color(0xFF2B1630)),
    ),
    VideoStyle.snowfield: NatureShot(
      horizon: 0.55,
      drift: 0,
      afloat: Afloat.snow,
      approach: false,
      mood: (Color(0xFF5F7796), Color(0xFF24344A)),
    ),
    VideoStyle.oasis: NatureShot(
      horizon: 0.53,
      drift: 0.012,
      sway: 0.003,
      water: true,
      words: NatureShot.below,
      mood: (Color(0xFF8A4A4A), Color(0xFF1E1830)),
    ),
    VideoStyle.cloudSea: NatureShot(
      horizon: 0.5,
      drift: 0.012,
      sway: 0.006,
      words: NatureShot.above,
      mood: (Color(0xFF8A7050), Color(0xFF2A2624)),
    ),
    VideoStyle.moonSea: NatureShot(
      horizon: 0.5,
      drift: 0,
      sway: 0.004,
      water: true,
      words: NatureShot.below,
      mood: (Color(0xFF1E2E4A), Color(0xFF060B16)),
    ),
    VideoStyle.olives: NatureShot(
      horizon: 0.46,
      drift: 0,
      sway: 0.0025,
      approach: false,
      words: NatureShot.above,
      mood: (Color(0xFF5F6A3C), Color(0xFF1C2410)),
    ),
    VideoStyle.duskDome: NatureShot(
      horizon: 0.72,
      drift: 0.015,
      words: NatureShot.above,
      mood: (Color(0xFF8A3A1E), Color(0xFF1E0E16)),
    ),
    VideoStyle.courtyard: NatureShot(
      horizon: 0.62,
      drift: 0,
      approach: false,
      afloat: Afloat.motes,
      words: NatureShot.below,
      mood: (Color(0xFF2A3558), Color(0xFF15120F)),
    ),
    VideoStyle.sunbeams: NatureShot(
      horizon: 0.45,
      drift: 0,
      afloat: Afloat.motes,
      words: NatureShot.below,
      mood: (Color(0xFF6A5842), Color(0xFF1E1812)),
    ),
    VideoStyle.whiteMosque: NatureShot(
      horizon: 0.53,
      drift: 0,
      sway: 0.0025,
      water: true,
      approach: false,
      words: NatureShot.below,
      mood: (Color(0xFF2A4A7A), Color(0xFF0B1426)),
    ),
    VideoStyle.arches: NatureShot(
      horizon: 0.6,
      drift: 0,
      afloat: Afloat.motes,
      mood: (Color(0xFF8A6A48), Color(0xFF33211A)),
    ),
    VideoStyle.doorway: NatureShot(
      horizon: 0.52,
      drift: 0,
      afloat: Afloat.motes,
      mood: (Color(0xFF7A5A34), Color(0xFF120D0A)),
    ),
    VideoStyle.lamps: NatureShot(
      horizon: 0.6,
      drift: 0,
      approach: false,
      afloat: Afloat.motes,
      words: NatureShot.below,
      mood: (Color(0xFF7A4E1E), Color(0xFF170E08)),
    ),
    VideoStyle.desertMosque: NatureShot(
      horizon: 0.55,
      drift: 0,
      stars: true,
      words: NatureShot.above,
      mood: (Color(0xFF22345A), Color(0xFF0B1020)),
    ),
  };
}

/// How a mood develops a photograph: its light, its colour, and what is laid over it.
class _Grade {
  const _Grade(this.bright, this.colour, this.r, this.g, this.b);

  final double bright, colour, r, g, b;

  static _Grade of(VideoMood mood) => switch (mood) {
    VideoMood.cinema => const _Grade(0.88, 0.85, 1, 0.97, 0.95),
    VideoMood.oldFilm => const _Grade(0.82, 0.5, 1.04, 0.95, 0.82),
    VideoMood.natural => const _Grade(1, 1, 1, 1, 1),
    VideoMood.warm => const _Grade(0.9, 0.85, 1.16, 0.96, 0.74),
    VideoMood.moonlight => const _Grade(0.74, 0.45, 0.72, 0.88, 1.18),
  };
}

/// A photograph with life in it, developed as the user chose.
class NatureScene extends VideoScene {
  NatureScene(this.look, {this.photo, this.shader, this.grain});

  final VideoLook look;

  /// Null until they are read: the mood's colours stand in.
  final ui.Image? photo;
  final ui.FragmentShader? shader;
  final ui.Image? grain;

  NatureShot get _shot => NatureShot.all[look.style.picture]!;

  static const _band = Rect.fromLTWH(0, 218, 360, 204);

  Rect get box => look.frameUsed == VideoFrame.band ? _band : filmRect;

  @override
  (Color, Color) get mood => _shot.mood;

  @override
  Color get footer => const Color(0xFFE3DDD0);

  @override
  WordStyle get words {
    final band = look.frameUsed == VideoFrame.band;
    final (ink, heard) = switch (look.ink) {
      VideoInk.white => (const Color(0xFFF8F4EC), const Color(0xFFFFD98F)),
      VideoInk.gold => (const Color(0xFFF2C66B), const Color(0xFFFFF1CC)),
    };
    return WordStyle(
      room: band ? const Rect.fromLTWH(24, 290, 312, 124) : _shot.words,
      ink: ink,
      heard: heard,
      largest: band ? 32 : 50,
      leading: band ? 0.92 : 1,
      shadow: const Shadow(color: Color(0xD9000000), blurRadius: 7),
    );
  }

  @override
  void paint(Canvas canvas, Moment now) {
    canvas.drawRect(filmRect, Paint()..color = const Color(0xFF000000));
    final box = this.box;
    final photo = this.photo, shader = this.shader;
    canvas
      ..save()
      ..clipRect(box);
    if (photo == null) {
      canvas.drawRect(box, vertical(box.top, box.bottom, [mood.$1, mood.$2]));
    } else {
      final shot = _shot;
      // Old film never lies quite still in its gate.
      final gate = look.mood == VideoMood.oldFilm ? (now.t * 12).floor() : 0;
      final jitter = gate == 0
          ? Offset.zero
          : Offset(_noise(gate) - 0.5, _noise(gate + 50) - 0.5) * 0.7;
      final p = now.progress;
      final zoom = shot.approach ? mix(1.05, 1.16, p) : mix(1.16, 1.05, p);
      if (shader == null) {
        _still(canvas, box, photo, zoom);
      } else {
        final grade = _Grade.of(look.mood);
        final values = [
          box.width + 2, box.height + 2,
          box.left - 1 + jitter.dx, box.top - 1 + jitter.dy,
          photo.width.toDouble(), photo.height.toDouble(),
          now.t,
          shot.horizon, shot.drift, shot.sway,
          shot.water ? 1.0 : 0.0,
          shot.stars ? 1.0 : 0.0,
          zoom, shot.focus, grade.bright, grade.colour,
          grade.r, grade.g, grade.b, //
        ];
        for (final (i, value) in values.indexed) {
          shader.setFloat(i, value);
        }
        shader.setImageSampler(0, photo);
        canvas.drawRect(box, Paint()..shader = shader);
      }
    }
    paintAfloat(canvas, _shot.afloat, now.t, now.voice);
    // The foot is darkened for the words and the reference.
    canvas
      ..drawRect(
        box,
        vertical(box.top, box.bottom, const [
          Color(0x1A000000),
          Color(0x00000000),
          Color(0x40000000),
          Color(0x8C000000),
        ]),
      )
      ..restore();
  }

  void _still(Canvas canvas, Rect box, ui.Image photo, double zoom) {
    final size = Size(photo.width.toDouble(), photo.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, size, box.size * zoom);
    canvas.drawImageRect(
      photo,
      Alignment.center.inscribe(fitted.source, Offset.zero & size),
      Rect.fromCenter(
        center: box.center,
        width: box.width * zoom,
        height: box.height * zoom,
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = const ColorFilter.mode(
          Color(0x40000000),
          BlendMode.srcATop,
        ),
    );
  }

  @override
  void paintFront(Canvas canvas, Moment now) {
    final old = look.mood == VideoMood.oldFilm;
    final strength = old
        ? 0.30
        : look.mood == VideoMood.cinema
        ? 0.08
        : 0.0;
    if (strength == 0) return;
    final box = this.box;
    canvas
      ..save()
      ..clipRect(box);
    final grain = this.grain;
    if (grain != null) {
      final frame = (now.t * 24).floor();
      final shift = Matrix4.identity()
        ..translateByDouble(_noise(frame) * 200, _noise(frame + 9) * 200, 0, 1);
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.overlay
          ..color = Color.fromRGBO(0, 0, 0, strength)
          ..shader = ui.ImageShader(
            grain,
            TileMode.repeated,
            TileMode.repeated,
            shift.storage,
          ),
      );
    }
    if (old) _wear(canvas, box, now.t);
    canvas.restore();
  }

  /// Specks, a scratch now and then, a breath of flicker.
  void _wear(Canvas canvas, Rect box, double t) {
    final frame = (t * 12).floor();
    final paint = Paint();
    for (var i = 0; i < box.height / 18; i++) {
      final q = frame * 37 + i * 7;
      if (_noise(q) < 0.62) continue;
      canvas.drawRect(
        Rect.fromLTWH(
          _noise(q + 2) * box.width,
          box.top + _noise(q + 3) * box.height,
          0.5 + _noise(q + 4) * 1.5,
          0.5 + _noise(q + 6) * 0.7,
        ),
        paint
          ..color = _noise(q + 5) > 0.3
              ? Color.fromRGBO(233, 228, 218, 0.25 + 0.4 * _noise(q + 1))
              : const Color(0x80000000),
      );
    }
    final slow = (t * 4).floor();
    if (_noise(slow + 3) > 0.72) {
      canvas.drawRect(
        Rect.fromLTWH(_noise(slow) * box.width, box.top, 0.5, box.height),
        paint..color = const Color(0x29FFFFFF),
      );
    }
    canvas.drawRect(
      box,
      paint..color = Color.fromRGBO(0, 0, 0, 0.05 * _noise(frame + 7)),
    );
  }

  @override
  void dispose() {
    photo?.dispose();
    shader?.dispose();
  }

  static double _noise(int n) {
    final x = math.sin(n * 91.7) * 43758.5;
    return x - x.floorToDouble();
  }
}
