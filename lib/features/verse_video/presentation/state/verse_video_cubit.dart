import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

/// Draws the moment `t` as RGBA bytes, `width` by `height`.
typedef FrameSource =
    Future<Uint8List> Function(double t, int width, int height);

/// The words of a verse, exactly as in the source the font sets.
typedef WordsOf = List<String> Function(VerseRef verse, VideoFont font);

enum VideoStep {
  /// Choosing.
  idle,

  /// Fetching the recitation.
  voice,

  /// Making the film.
  making,
}

enum VideoProblem { voice, film }

class VerseVideoState extends Equatable {
  const VerseVideoState({
    required this.look,
    required this.passage,
    required this.timeline,
    this.reciterId,
    this.voice,
    this.step = VideoStep.idle,
    this.progress = 0,
    this.problem,
  });

  final VideoLook look;
  final Passage passage;
  final int? reciterId;

  /// The recitation of exactly these verses by this reciter, once fetched.
  final VerseVoice? voice;
  final VerseTimeline timeline;
  final VideoStep step;

  /// Of [VideoStep.making], 0 to 1.
  final double progress;
  final VideoProblem? problem;

  int get first => passage.first;
  int get last => passage.last;

  bool get busy => step != VideoStep.idle;

  /// Whether the film has a reciter.
  bool get recited => look.voice && reciterId != null;

  @override
  List<Object?> get props => [
    look,
    passage,
    reciterId,
    voice,
    timeline,
    step,
    progress,
    problem,
  ];
}

/// The studio's choices, the recitation behind them and the film being made.
class VerseVideoCubit extends Cubit<VerseVideoState> {
  VerseVideoCubit({
    required this.sura,
    required int verse,
    required this.versesInSura,
    required this.wordsOf,
    required this.services,
    int? reciterId,
    math.Random? random,
  }) : _random = random ?? math.Random(),
       _own = Passage(sura, verse),
       super(
         _begin(
           _ownStyle(services.store.load()),
           Passage(sura, verse),
           wordsOf,
           services.voices == null ? null : reciterId,
         ),
       ) {
    _kept = state.look.style;
  }

  final int sura;
  final int versesInSura;

  final WordsOf wordsOf;
  final VerseVideoServices services;
  final math.Random _random;

  /// The most words in one film, unless one verse alone has more: about two minutes.
  static const mostWords = 90;

  static const fps = 24;

  /// Which preparation is the last asked for.
  int _asked = 0;
  Future<bool>? _preparing;
  bool _cancelled = false;

  /// The studio opens on the verse it was asked for, so never on an occasion.
  static VideoLook _ownStyle(VideoLook look) => look.style.isOccasion
      ? look.copyWith(style: const VideoLook().style)
      : look;

  static VerseVideoState _begin(
    VideoLook look,
    Passage own,
    WordsOf wordsOf,
    int? reciterId,
  ) => VerseVideoState(
    look: look,
    passage: own,
    reciterId: reciterId,
    timeline: _lay(look, own, wordsOf, null),
  );

  static VerseTimeline _lay(
    VideoLook look,
    Passage passage,
    WordsOf wordsOf,
    VerseVoice? voice,
  ) => VerseTimeline.of([
    for (var n = passage.first; n <= passage.last; n++)
      VerseSpeech(
        number: n,
        words: wordsOf(VerseRef(passage.sura, n), look.font),
        length: voice?.lengths[n - passage.first],
        times: voice?.times[n - passage.first],
      ),
  ], capacity: look.frameUsed == VideoFrame.band ? 30 : 46);

  /// The verses the user came with: every style but the occasions shows them.
  Passage _own;

  /// What was chosen for an occasion, where it was not the first of its verses.
  final _chosen = <VideoStyle, Passage>{};

  /// The style to begin with next time. An occasion is not kept: it has verses of its own.
  late VideoStyle _kept;

  Passage passageOf(VideoStyle style) => style.isOccasion
      ? _chosen[style] ?? occasionPassages[style]!.first
      : _own;

  /// The words of a film of [look] beside the one on the screen.
  VerseTimeline timelineOf(VideoLook look) {
    final passage = passageOf(look.style);
    return passage == state.passage
        ? state.timeline
        : _lay(look, passage, wordsOf, null);
  }

  void _show({
    VideoLook? look,
    int? reciterId,
    VerseVoice? voice,
    bool dropVoice = false,
  }) {
    final newLook = look ?? state.look;
    final passage = passageOf(newLook.style);
    final drop = dropVoice || passage != state.passage;
    final heard = drop ? null : voice ?? state.voice;
    if (drop) _asked++;
    emit(
      VerseVideoState(
        look: newLook,
        passage: passage,
        reciterId: reciterId ?? state.reciterId,
        voice: heard,
        timeline: _lay(newLook, passage, wordsOf, newLook.voice ? heard : null),
        step: drop && state.step == VideoStep.voice
            ? VideoStep.idle
            : state.step,
      ),
    );
  }

  void setLook(VideoLook look) {
    if (state.step == VideoStep.making || look == state.look) return;
    _show(look: look);
    if (!look.style.isOccasion) _kept = look.style;
    unawaited(services.store.save(look.copyWith(style: _kept)));
  }

  /// Another style, and for a photograph another mood, by chance. Never an occasion, which would change
  /// the verses too.
  void surprise() {
    final styles = [
      for (final style in VideoStyle.values)
        if (style != state.look.style && !style.isOccasion) style,
    ];
    setLook(
      state.look.copyWith(
        style: styles[_random.nextInt(styles.length)],
        mood: VideoMood.values[_random.nextInt(VideoMood.values.length)],
      ),
    );
  }

  void setReciter(int? reciterId) {
    if (reciterId == null ||
        services.voices == null ||
        reciterId == state.reciterId) {
      return;
    }
    _show(reciterId: reciterId, dropVoice: true);
  }

  /// The last verse a film that begins at [first] can go on to.
  int furthest(int first) {
    var words = wordsOf(VerseRef(sura, first), state.look.font).length;
    var last = first;
    while (last < versesInSura) {
      words += wordsOf(VerseRef(sura, last + 1), state.look.font).length;
      if (words > mostWords) break;
      last++;
    }
    return last;
  }

  void setVerses(int first, int last) {
    if (state.step == VideoStep.making) return;
    final to = last.clamp(first, furthest(first));
    final own = Passage(sura, first, to);
    if (own == _own) return;
    _own = own;
    _show();
  }

  /// Another of the verses that go with the occasion on the screen.
  void setOccasionPassage(Passage passage) {
    if (state.step == VideoStep.making || !state.look.style.isOccasion) return;
    _chosen[state.look.style] = passage;
    _show();
  }

  void _step(VideoStep step, {double progress = 0, VideoProblem? problem}) {
    if (isClosed) return;
    emit(
      VerseVideoState(
        look: state.look,
        passage: state.passage,
        reciterId: state.reciterId,
        voice: state.voice,
        timeline: state.timeline,
        step: step,
        progress: progress,
        problem: problem,
      ),
    );
  }

  /// Fetches the recitation, if the film has one and it is not here yet. Answers whether the film
  /// can be heard, or made, now.
  Future<bool> prepareVoice() {
    if (!state.recited || state.voice != null) return Future.value(true);
    if (state.step == VideoStep.voice && _preparing != null) {
      return _preparing!;
    }
    return _preparing = _prepare();
  }

  Future<bool> _prepare() async {
    final asked = ++_asked;
    _step(VideoStep.voice);
    try {
      final voice = await services.voices!.prepare(
        reciterId: state.reciterId!,
        verses: [
          for (var n = state.first; n <= state.last; n++)
            VerseRef(state.passage.sura, n),
        ],
      );
      if (isClosed || asked != _asked) return false;
      _show(voice: voice);
      _step(VideoStep.idle);
      return true;
    } on Object {
      if (asked == _asked) _step(VideoStep.idle, problem: VideoProblem.voice);
      return false;
    }
  }

  /// The film's size: full where the phone draws a frame quickly, and smaller where it does not.
  static const _full = (1080, 1920);
  static const _light = (720, 1280);
  static const _slow = Duration(milliseconds: 130);

  /// How many frames are drawn at once. Reading one back from the graphics chip is mostly waiting, so
  /// three together are twice as fast as one by one; a fourth gains nothing and holds 8 MB more.
  static const _ahead = 3;

  /// Makes the film on the phone, frame by frame, and answers its file; null when it was given up
  /// or failed.
  Future<String?> make(FrameSource frames) async {
    if (state.busy) return null;
    _cancelled = false;
    _step(VideoStep.making);
    final encoder = services.encoder;
    final timeline = state.timeline;
    final drawn = Queue<Future<Uint8List>>();
    try {
      final folder = await services.folder();
      await folder.create(recursive: true);
      final path = '${folder.path}${Platform.pathSeparator}verse.mp4';
      // The first frame also prepares what the others draw from: the second is timed.
      await frames(0, _full.$1, _full.$2);
      final watch = Stopwatch()..start();
      await frames(timeline.duration / 2, _full.$1, _full.$2);
      final (width, height) = watch.elapsed > _slow ? _light : _full;
      await encoder.start(
        path: path,
        width: width,
        height: height,
        fps: fps,
        audio: state.recited ? state.voice?.path : null,
      );
      final count = (timeline.duration * fps).ceil();
      // While the device writes one frame the next ones are drawn.
      Future<void> written = Future.value();
      var next = 0;
      for (var i = 0; i < count && !_cancelled; i++) {
        while (drawn.length < _ahead && next < count) {
          drawn.add(frames(next++ / fps, width, height)..ignore());
        }
        final frame = await drawn.removeFirst();
        await written;
        if (_cancelled) break;
        written = encoder.add(frame)..ignore();
        if (i % 6 == 0) _step(VideoStep.making, progress: i / count);
      }
      await written;
      if (_cancelled) {
        await encoder.cancel();
        _step(VideoStep.idle);
        return null;
      }
      await encoder.finish();
      _step(VideoStep.idle);
      return path;
    } on Object {
      try {
        await encoder.cancel();
      } on Object {
        // There was nothing to give up.
      }
      _step(VideoStep.idle, problem: _cancelled ? null : VideoProblem.film);
      return null;
    } finally {
      // The film they are drawn from is let go of after this.
      for (final frame in drawn) {
        try {
          await frame;
        } on Object {
          // It is not needed any more.
        }
      }
    }
  }

  void cancel() => _cancelled = true;

  @override
  Future<void> close() async {
    _cancelled = true;
    _asked++;
    try {
      await services.voices?.clear();
    } on Object {
      // The device empties its temporary folder when it needs to.
    }
    return super.close();
  }
}
