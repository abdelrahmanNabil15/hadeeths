import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

/// The photographs, the shader that moves them and the film grain, read when they are needed. One
/// photograph is kept in full, the one on the screen; the others are small.
class VideoAssets {
  VideoAssets(this._bundle);

  VideoAssets._none() : _bundle = null;

  static final none = VideoAssets._none();

  final AssetBundle? _bundle;

  static String path(VideoStyle style) =>
      'assets/verse_video/${style.picture.name}.webp';
  static const shaderPath = 'shaders/verse_nature.frag';

  static const _smallWidth = 300;

  /// More than the gallery shows at once; the one longest unused goes first.
  static const _smallKept = 18;

  final _small = <VideoStyle, ui.Image>{};
  (VideoStyle, ui.Image)? _full;
  ui.FragmentProgram? _program;
  ui.Image? _grain;

  /// The full one where it is wanted and read, or else the small one. The caller's own: dispose it.
  ui.Image? photo(VideoStyle of, {required bool small}) {
    final style = of.picture;
    final full = _full;
    final image = !small && full != null && full.$1 == style
        ? full.$2
        : _small[style];
    return image?.clone();
  }

  ui.FragmentShader? shader() => _program?.fragmentShader();

  ui.Image? get grain => _grain;

  /// Reads the small picture of [of]. Answers whether there is something new to draw.
  Future<bool> loadSmall(VideoStyle of) async {
    final style = of.picture;
    if (!style.isPhoto) return false;
    final kept = _small.remove(style);
    if (kept != null) {
      _small[style] = kept;
      return false;
    }
    final image = await _read(style, _smallWidth);
    if (image == null) return false;
    _small.remove(style)?.dispose();
    _small[style] = image;
    if (_small.length > _smallKept) {
      _small.remove(_small.keys.first)?.dispose();
    }
    return true;
  }

  /// Reads all that [of] needs to move.
  Future<bool> loadFull(VideoStyle of) async {
    final style = of.picture;
    if (!style.isPhoto || _full?.$1 == style) return false;
    await _loadProgram();
    _grain ??= await _makeGrain();
    final image = await _read(style, null);
    if (image == null) return false;
    _full?.$2.dispose();
    _full = (style, image);
    return true;
  }

  Future<void> _loadProgram() async {
    if (_program != null || _bundle == null) return;
    try {
      _program = await ui.FragmentProgram.fromAsset(shaderPath);
    } on Object {
      // The photograph then only comes nearer.
    }
  }

  Future<ui.Image?> _read(VideoStyle style, int? width) async {
    final bundle = _bundle;
    if (bundle == null) return null;
    try {
      final buffer = await bundle.loadBuffer(path(style));
      final codec = await ui.instantiateImageCodecFromBuffer(
        buffer,
        targetWidth: width,
      );
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } on Object {
      return null;
    }
  }

  static Future<ui.Image> _makeGrain() {
    const side = 200;
    final random = math.Random(7);
    final pixels = Uint8List(side * side * 4);
    for (var i = 0; i < pixels.length; i += 4) {
      final v =
          128 +
          (random.nextDouble() +
                  random.nextDouble() +
                  random.nextDouble() -
                  1.5) *
              150;
      final grey = v.round().clamp(0, 255);
      pixels
        ..[i] = grey
        ..[i + 1] = grey
        ..[i + 2] = grey
        ..[i + 3] = 255;
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      side,
      side,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  void dispose() {
    for (final image in _small.values) {
      image.dispose();
    }
    _small.clear();
    _full?.$2.dispose();
    _full = null;
    _grain?.dispose();
    _grain = null;
  }
}
