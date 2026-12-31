import 'package:equatable/equatable.dart';

/// The shelves the styles are kept on.
enum VideoFamily { nature, motion, script }

/// Every way a verse can be filmed. The names are saved: never rename one.
enum VideoStyle {
  // A photograph that breathes: clouds drift, grass sways, water ripples.
  field(VideoFamily.nature),
  milkyWay(VideoFamily.nature),
  loneTree(VideoFamily.nature),
  valley(VideoFamily.nature),
  sunset(VideoFamily.nature),
  dunes(VideoFamily.nature),
  waves(VideoFamily.nature),
  forest(VideoFamily.nature),
  peaks(VideoFamily.nature),
  meadow(VideoFamily.nature),
  waterfall(VideoFamily.nature),
  palms(VideoFamily.nature),
  // Drawn, and moved by the reciter's voice.
  stars(VideoFamily.motion),
  sea(VideoFamily.motion),
  window(VideoFamily.motion),
  rosette(VideoFamily.motion),
  day(VideoFamily.motion),
  aurora(VideoFamily.motion),
  lanterns(VideoFamily.motion),
  rain(VideoFamily.motion),
  moon(VideoFamily.motion),
  silk(VideoFamily.motion),
  goldDust(VideoFamily.motion),
  ripples(VideoFamily.motion),
  // The words are the picture.
  journey(VideoFamily.script),
  manuscript(VideoFamily.script),
  goldLeaf(VideoFamily.script),
  oneWord(VideoFamily.script),
  carved(VideoFamily.script),
  nightInk(VideoFamily.script);

  const VideoStyle(this.family);

  final VideoFamily family;

  static List<VideoStyle> of(VideoFamily family) => [
    for (final style in values)
      if (style.family == family) style,
  ];
}

/// How a photograph is developed.
enum VideoMood { cinema, oldFilm, natural, warm, moonlight }

/// The whole screen, or a wide picture between two dark margins.
enum VideoFrame { full, band }

enum VideoInk { white, gold }

enum VideoFont { mushaf, amiri }

/// What the user chose, so the next video starts from it. It stays on the phone.
class VideoLook extends Equatable {
  const VideoLook({
    this.style = VideoStyle.field,
    this.mood = VideoMood.cinema,
    this.frame = VideoFrame.full,
    this.ink = VideoInk.white,
    this.font = VideoFont.mushaf,
    this.voice = true,
  });

  final VideoStyle style;
  final VideoMood mood;
  final VideoFrame frame;
  final VideoInk ink;
  final VideoFont font;

  /// Whether the reciter is heard.
  final bool voice;

  /// The mood, the frame and the ink are a photograph's; a drawn style has its own.
  bool get isNature => style.family == VideoFamily.nature;

  VideoFrame get frameUsed => isNature ? frame : VideoFrame.full;

  VideoLook copyWith({
    VideoStyle? style,
    VideoMood? mood,
    VideoFrame? frame,
    VideoInk? ink,
    VideoFont? font,
    bool? voice,
  }) => VideoLook(
    style: style ?? this.style,
    mood: mood ?? this.mood,
    frame: frame ?? this.frame,
    ink: ink ?? this.ink,
    font: font ?? this.font,
    voice: voice ?? this.voice,
  );

  @override
  List<Object?> get props => [style, mood, frame, ink, font, voice];
}

abstract interface class VideoLookStore {
  VideoLook load();
  Future<void> save(VideoLook look);
  Future<void> clear();
}
