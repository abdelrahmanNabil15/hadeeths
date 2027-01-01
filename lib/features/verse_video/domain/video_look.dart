import 'package:equatable/equatable.dart';

/// The shelves the styles are kept on.
enum VideoFamily { nature, mosques, motion, script, occasions }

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
  blossom(VideoFamily.nature),
  autumn(VideoFamily.nature),
  lavender(VideoFamily.nature),
  snowfield(VideoFamily.nature),
  oasis(VideoFamily.nature),
  cloudSea(VideoFamily.nature),
  moonSea(VideoFamily.nature),
  olives(VideoFamily.nature),
  // Photographs too, of places that are nobody's.
  duskDome(VideoFamily.mosques),
  courtyard(VideoFamily.mosques),
  sunbeams(VideoFamily.mosques),
  whiteMosque(VideoFamily.mosques),
  arches(VideoFamily.mosques),
  doorway(VideoFamily.mosques),
  lamps(VideoFamily.mosques),
  desertMosque(VideoFamily.mosques),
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
  clouds(VideoFamily.motion),
  fireflies(VideoFamily.motion),
  snow(VideoFamily.motion),
  petals(VideoFamily.motion),
  skyLanterns(VideoFamily.motion),
  galaxy(VideoFamily.motion),
  glass(VideoFamily.motion),
  gradient(VideoFamily.motion),
  // The words are the picture.
  journey(VideoFamily.script),
  manuscript(VideoFamily.script),
  goldLeaf(VideoFamily.script),
  oneWord(VideoFamily.script),
  carved(VideoFamily.script),
  nightInk(VideoFamily.script),
  minimal(VideoFamily.script),
  neon(VideoFamily.script),
  emerald(VideoFamily.script),
  sand(VideoFamily.script),
  // A day with its own verses, its name written large over a photograph of another style.
  ramadan(VideoFamily.occasions, desertMosque),
  friday(VideoFamily.occasions, sunbeams),
  lastTen(VideoFamily.occasions, milkyWay),
  eidFitr(VideoFamily.occasions, duskDome);

  const VideoStyle(this.family, [this._picture]);

  final VideoFamily family;
  final VideoStyle? _picture;

  /// The style whose photograph this one shows.
  VideoStyle get picture => _picture ?? this;

  bool get isOccasion => family == VideoFamily.occasions;

  bool get isPhoto =>
      family == VideoFamily.nature ||
      family == VideoFamily.mosques ||
      isOccasion;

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
  bool get isPhoto => style.isPhoto;

  /// An occasion needs the height for its title.
  bool get hasFrames => isPhoto && !style.isOccasion;

  VideoFrame get frameUsed => hasFrames ? frame : VideoFrame.full;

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
