import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_sheet.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_flow.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_picker.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/film_art.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_assets.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/video_film.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';
import 'package:mynewapp/features/verse_video/presentation/state/verse_video_cubit.dart';
import 'package:mynewapp/features/verse_video/presentation/video_labels.dart';
import 'package:mynewapp/features/verse_video/presentation/widgets/film_stage.dart';
import 'package:mynewapp/features/verse_video/presentation/widgets/look_sheet.dart';
import 'package:mynewapp/features/verse_video/presentation/widgets/style_gallery.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Makes a film of a verse, or a few, recited: a shelf of styles to swipe through, the one in the
/// middle alive.
class VerseVideoPage extends StatefulWidget {
  const VerseVideoPage({
    super.key,
    required this.text,
    required this.verse,
    required this.services,
    this.lines,
    this.riwaya = QuranRiwaya.hafs,
    this.chooseReciter,
    this.haptics = const SystemHaptics(),
  });

  final QuranText text;
  final VerseRef verse;
  final VerseVideoServices services;

  /// The mushaf's own words; without them every film is set from [text].
  final MushafLines? lines;
  final QuranRiwaya riwaya;

  /// Opens the reciters; the one chosen is then in the settings.
  final Future<void> Function(BuildContext context)? chooseReciter;
  final Haptics haptics;

  @override
  State<VerseVideoPage> createState() => _VerseVideoPageState();
}

class _VerseVideoPageState extends State<VerseVideoPage>
    with WidgetsBindingObserver {
  late final VerseVideoCubit _cubit = VerseVideoCubit(
    sura: widget.verse.sura,
    verse: widget.verse.verse,
    versesInSura: widget.text.versesIn(widget.verse.sura),
    wordsOf: _wordsOf,
    services: widget.services,
    reciterId: context.read<SettingsCubit>().state.reciterOf(widget.riwaya),
  );
  late final _assets = VideoAssets(DefaultAssetBundle.of(context));

  QuranAudioPlayer? _player;
  StreamSubscription<QuranAudioEngineState>? _heard;
  bool _playing = false;
  int _run = 0;

  /// Counts what the pictures are drawn from, so that they are drawn again when more is read.
  int _drawn = 0;

  /// Counts the times the shelf was turned by something other than a finger.
  int _turned = 0;

  OccasionDay _day = const OccasionDay();

  /// The occasions' verses are numbered as Hafs is.
  late final _families = [
    for (final family in VideoFamily.values)
      if (family != VideoFamily.occasions || widget.riwaya == QuranRiwaya.hafs)
        family,
  ];

  VideoFilm? _film;
  Object? _filmOf;

  int get _sura => widget.verse.sura;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    unawaited(_readDay());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The graphics memory may be lost while the app is away.
    if (state == AppLifecycleState.resumed) {
      setState(() => _drawn++);
      unawaited(_readDay());
    }
    if (state == AppLifecycleState.paused) _silence();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_heard?.cancel());
    unawaited(_player?.dispose());
    unawaited(_cubit.close());
    _film?.dispose();
    _assets.dispose();
    super.dispose();
  }

  /// Reads the picture in the middle, and small ones of those beside it.
  Future<void> _load() async {
    final style = _cubit.state.look.style;
    final shelf = VideoStyle.of(style.family);
    final at = shelf.indexOf(style);
    for (final near in [at, at - 1, at + 1, at - 2, at + 2]) {
      if (near < 0 || near >= shelf.length) continue;
      if (await _assets.loadSmall(shelf[near])) _refresh();
    }
    if (_cubit.state.look.style == style && await _assets.loadFull(style)) {
      _refresh();
    }
  }

  void _refresh() {
    if (mounted) setState(() => _drawn++);
  }

  List<String>? _mushafWords(VerseRef verse) {
    final lines = widget.lines;
    final start = lines?.pageOf(verse);
    if (lines == null || start == null) return null;
    final words = <String>[];
    for (var page = start; page <= lines.pages; page++) {
      for (final line in lines.page(page).whereType<VerseLine>()) {
        for (final piece in line.pieces) {
          if (piece.sura != verse.sura || piece.verse != verse.verse) continue;
          words.addAll(piece.words);
          if (piece.endsHere) return words;
        }
      }
    }
    return null;
  }

  List<String> _wordsOf(VerseRef verse, VideoFont font) {
    if (font == VideoFont.mushaf) {
      final words = _mushafWords(verse);
      if (words != null) return words;
    }
    final text = widget.text.verse(verse.sura, verse.verse).text;
    final opening = verse.verse == 1 && widget.riwaya == QuranRiwaya.hafs
        ? leadingBasmala(widget.text, verse.sura)
        : null;
    return (opening == null ? text : text.substring(opening.length + 1)).split(
      ' ',
    );
  }

  String _reference(Passage passage) {
    final l10n = context.l10n;
    final digits = context.digits;
    final sura = suraName(context, passage.sura);
    return passage.first == passage.last
        ? l10n.verseReference(digits.format(passage.first), sura)
        : l10n.verseReferenceRange(
            digits.format(passage.first),
            sura,
            digits.format(passage.last),
          );
  }

  FilmLabels _labelsOf(Passage passage) => (
    reference: _reference(passage),
    app: context.l10n.appName,
    direction: Directionality.of(context),
  );

  FilmLabels get _labels => _labelsOf(_cubit.state.passage);

  Future<void> _readDay() async {
    final day = await widget.services.occasionDay?.call();
    if (day == null || !mounted || day == _day) return;
    setState(() {
      _day = day;
      _drawn++;
    });
  }

  VideoFilm _make(VideoLook look, {required double scale, bool small = false}) {
    final state = _cubit.state;
    final passage = _cubit.passageOf(look.style);
    return VideoFilm(
      look: look,
      timeline: _cubit.timelineOf(look),
      labels: _labelsOf(passage),
      title: context.l10n.occasionTitle(
        look.style,
        _day,
        context.digits.format,
      ),
      script: WordScript(
        look.font,
        widget.riwaya,
        mushafWords: look.font == VideoFont.mushaf && widget.lines != null,
      ),
      assets: _assets,
      loudness: state.recited && passage == state.passage
          ? state.voice?.loudness
          : null,
      scale: scale,
      small: small,
    );
  }

  /// The film in the middle, made again only when something it shows has changed.
  VideoFilm _current(double scale) {
    final state = _cubit.state;
    final of = (
      state.look,
      state.timeline,
      state.voice,
      _labels,
      scale,
      _drawn,
    );
    if (_film == null || _filmOf != of) {
      final old = _film;
      _film = _make(state.look, scale: scale);
      _filmOf = of;
      // The frame on the screen may still draw from it.
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    }
    return _film!;
  }

  void _silence() {
    if (!_playing) return;
    unawaited(_player?.stop());
    if (mounted) setState(() => _playing = false);
  }

  /// Plays the film from its beginning, with its recitation; or stops it.
  Future<void> _play() async {
    if (_cubit.state.step == VideoStep.making) return;
    widget.haptics.selection();
    if (_playing) return _silence();
    if (!_cubit.state.recited) return setState(() => _run++);
    if (!await _cubit.prepareVoice() || !mounted) return;
    final voice = _cubit.state.voice;
    final player = _player ??= widget.services.player?.call();
    if (voice == null || player == null) return;
    _heard ??= player.stateStream.listen((state) {
      if (!mounted || !_playing) return;
      switch (state) {
        case QuranAudioEngineState.playing when !_started:
          _started = true;
          setState(() => _run++);
        case QuranAudioEngineState.completed:
          setState(() => _playing = false);
        case _:
      }
    });
    _started = false;
    setState(() => _playing = true);
    try {
      await player.play(Uri.file(voice.path));
    } on Object {
      if (mounted) setState(() => _playing = false);
    }
  }

  /// Whether the player has begun what it was last given.
  bool _started = false;

  Future<void> _save() async {
    if (_cubit.state.busy) return;
    _silence();
    if (!await _cubit.prepareVoice() || !mounted) return;
    final film = _make(_cubit.state.look, scale: 3);
    final text = _labels.reference;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.verseVideoFailed;
    try {
      final path = await _cubit.make(film.frame);
      if (path == null || !mounted) return;
      widget.haptics.selection();
      await _handOver(path, text);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      film.dispose();
    }
  }

  /// Offers to save the film or share it, until the user is done: making it again would take as long
  /// as it did.
  Future<void> _handOver(String path, String text) async {
    final sharer = widget.services.sharer;
    if (!await sharer.canSave()) return sharer.shareVideo(path, text: text);
    if (!mounted) return;
    final l10n = context.l10n;
    var title = l10n.verseVideoReady;
    var saved = false;
    while (true) {
      if (!mounted) return;
      final next = await showOptionsSheet<_HandOver>(
        context,
        title: title,
        options: [
          if (!saved)
            SheetOption(
              value: _HandOver.save,
              label: l10n.verseVideoSave,
              icon: Icons.download_rounded,
            ),
          SheetOption(
            value: _HandOver.share,
            label: l10n.verseVideoShare,
            icon: Icons.share,
          ),
        ],
      );
      switch (next) {
        case null:
          return;
        case _HandOver.share:
          await sharer.shareVideo(path, text: text);
        case _HandOver.save:
          try {
            await sharer.saveVideo(path);
            saved = true;
            title = l10n.verseVideoSaved;
            widget.haptics.selection();
          } on Object {
            title = l10n.verseVideoSaveFailed;
          }
      }
    }
  }

  void _look(VideoLook look) {
    _silence();
    _cubit.setLook(look);
    unawaited(_load());
  }

  void _family(VideoFamily family) {
    if (family == _cubit.state.look.style.family) return;
    _turned++;
    _look(
      _cubit.state.look.copyWith(
        style: family == VideoFamily.occasions
            ? _day.nearest
            : VideoStyle.of(family).first,
      ),
    );
  }

  void _surprise() {
    widget.haptics.selection();
    _silence();
    _turned++;
    _cubit.surprise();
    unawaited(_load());
  }

  /// Whether the gallery lies over the film, which then gives way to a picture of itself: even
  /// standing still it would be drawn again for every frame of the gallery's scrolling.
  bool _covered = false;

  /// Every style at a glance, to go to one at once.
  Future<void> _gallery() async {
    _silence();
    setState(() => _covered = true);
    final look = _cubit.state.look;
    final style = await showStyleGallery(
      context,
      selected: look.style,
      families: _families,
      load: _assets.loadSmall,
      posterOf: (style) => _poster(look.copyWith(style: style)),
    );
    if (mounted) setState(() => _covered = false);
    if (style == null || !mounted || style == _cubit.state.look.style) return;
    widget.haptics.selection();
    _turned++;
    _look(_cubit.state.look.copyWith(style: style));
  }

  FilmPoster _poster(VideoLook look, {Object? also}) => FilmPoster(
    id: (
      look,
      _cubit.timelineOf(look).pages.first,
      _labelsOf(_cubit.passageOf(look.style)),
      _day,
      also,
    ),
    build: () => _make(look, scale: 2, small: true),
  );

  Future<void> _pick({required bool first}) async {
    final l10n = context.l10n;
    final state = _cubit.state;
    final verse = await pickVerse(
      context,
      title:
          '${first ? l10n.verseFrom : l10n.verseTo} · '
          '${suraName(context, _sura)}',
      from: first ? 1 : state.first,
      to: first ? widget.text.versesIn(_sura) : _cubit.furthest(state.first),
      selected: first ? state.first : state.last,
    );
    if (verse == null || !mounted) return;
    widget.haptics.selection();
    _silence();
    first
        ? _cubit.setVerses(verse, state.last < verse ? verse : state.last)
        : _cubit.setVerses(state.first, verse);
  }

  /// Another of the verses that go with the occasion.
  Future<void> _pickPassage() async {
    final passage = await showOptionsSheet<Passage>(
      context,
      title: context.l10n.videoStyle(_cubit.state.look.style),
      options: [
        for (final passage in occasionPassages[_cubit.state.look.style]!)
          SheetOption(
            value: passage,
            label: _reference(passage),
            icon: Icons.menu_book_outlined,
          ),
      ],
    );
    if (passage == null || !mounted || passage == _cubit.state.passage) return;
    widget.haptics.selection();
    _silence();
    _cubit.setOccasionPassage(passage);
  }

  String? _reciterName() {
    final id = _cubit.state.reciterId;
    if (id == null) return null;
    final whole = SuraRecitations.of(id);
    final name =
        whole?.latin ?? context.read<SettingsCubit>().state.quranReciterName;
    return name == null ? null : reciterNames(context, name).$1;
  }

  Future<void> _sound() async {
    final l10n = context.l10n;
    final state = _cubit.state;
    final name = _reciterName();
    final chosen = await showOptionsSheet<_Sound>(
      context,
      title: l10n.verseVideoReciter,
      options: [
        if (state.reciterId != null)
          SheetOption(
            value: _Sound.on,
            label: name ?? l10n.quranReciterCurrent,
            icon: Icons.headphones,
          ),
        if (widget.chooseReciter != null)
          SheetOption(
            value: _Sound.choose,
            label: l10n.verseVideoReciterChange,
            icon: Icons.tune,
          ),
        SheetOption(
          value: _Sound.off,
          label: l10n.verseVideoSilent,
          icon: Icons.volume_off,
        ),
      ],
    );
    if (chosen == null || !mounted) return;
    _silence();
    if (chosen == _Sound.choose) {
      await widget.chooseReciter!(context);
      if (!mounted) return;
      _cubit.setReciter(
        context.read<SettingsCubit>().state.reciterOf(widget.riwaya),
      );
    }
    _cubit.setLook(_cubit.state.look.copyWith(voice: chosen != _Sound.off));
  }

  void _tell(VerseVideoState state) {
    final l10n = context.l10n;
    final message = switch (state.problem) {
      VideoProblem.voice => l10n.verseVideoVoiceFailed,
      VideoProblem.film => l10n.verseVideoFailed,
      null => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<VerseVideoCubit, VerseVideoState>(
        bloc: _cubit,
        listenWhen: (before, now) =>
            now.problem != null && before.problem != now.problem,
        listener: (context, state) => _tell(state),
        builder: (context, state) {
          final l10n = context.l10n;
          final look = state.look;
          final shelf = VideoStyle.of(look.style.family);
          return CardStudio(
            title: l10n.verseVideo,
            mood: VideoFilm.moodOf(look.style),
            carousel: IgnorePointer(
              ignoring: state.step == VideoStep.making,
              child: CardCarousel(
                key: ValueKey((look.style.family, _turned)),
                count: shelf.length,
                initial: shelf.indexOf(look.style),
                aspectRatio: (_) => filmSize.aspectRatio,
                label: l10n.verseVideoDesignLabel(
                  l10n.videoStyle(look.style),
                  _labels.reference,
                ),
                onTapCurrent: _play,
                onChanged: (i) {
                  widget.haptics.selection();
                  _look(look.copyWith(style: shelf[i]));
                },
                itemBuilder: (context, i) => shelf[i] == look.style && !_covered
                    ? _live(state)
                    : _waiting(look.copyWith(style: shelf[i])),
              ),
            ),
            controls: _controls(l10n, state),
            action: _action(l10n, state),
            trailing: state.step == VideoStep.making
                ? null
                : GlassIconButton(
                    icon: Icons.grid_view_rounded,
                    label: l10n.verseVideoAll,
                    onTap: _gallery,
                  ),
          );
        },
      );

  Widget _waiting(VideoLook look) =>
      CardFrame(painter: _poster(look, also: _drawn));

  Widget _live(VerseVideoState state) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x73000000),
          blurRadius: 22,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final pixels = MediaQuery.devicePixelRatioOf(context);
              final scale = (constraints.maxWidth * pixels / filmSize.width)
                  .clamp(1.0, 3.0);
              return FilmStage(
                film: _current(scale),
                run: _run,
                still: state.step == VideoStep.making,
              );
            },
          ),
          if (!_playing && state.step != VideoStep.making)
            PositionedDirectional(
              end: AppSpacing.md,
              top: AppSpacing.md,
              child: _PlayBadge(busy: state.step == VideoStep.voice),
            ),
        ],
      ),
    ),
  );

  Widget _action(AppLocalizations l10n, VerseVideoState state) {
    if (state.step == VideoStep.making) {
      return Center(
        child: GlassPill(
          label: l10n.verseVideoCancel,
          selected: false,
          onTap: _cubit.cancel,
        ),
      );
    }
    final preparing = state.step == VideoStep.voice;
    return Row(
      children: [
        _SurpriseButton(label: l10n.verseVideoSurprise, onTap: _surprise),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: GlassShareButton(
            label: preparing ? l10n.verseVideoPreparing : l10n.verseVideoMake,
            busy: preparing,
            onTap: _save,
          ),
        ),
      ],
    );
  }

  Widget _controls(AppLocalizations l10n, VerseVideoState state) {
    if (state.step == VideoStep.making) {
      return _Progress(progress: state.progress);
    }
    final digits = context.digits;
    final look = state.look;
    final sura = suraName(context, _sura);
    const gap = SizedBox.square(dimension: AppSpacing.md);
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    Widget pair(Widget a, Widget b) => stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, gap, b],
          )
        : IntrinsicHeight(
            // A long value is drawn smaller; its field stays as tall as the one beside it.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: a),
                gap,
                Expanded(child: b),
              ],
            ),
          );
    // Without the mushaf's words there is one font to set them in.
    final fonts = widget.lines != null && widget.riwaya == QuranRiwaya.hafs;
    final voice = widget.services.voices == null
        ? null
        : GlassField(
            label: l10n.verseVideoReciter,
            value: state.recited
                ? _reciterName() ?? l10n.quranReciterCurrent
                : l10n.verseVideoSilent,
            onTap: _sound,
          );
    final details = look.isPhoto || fonts
        ? GlassField(
            label: l10n.verseVideoLook,
            value: look.style.isOccasion
                ? look.ink == VideoInk.white
                      ? l10n.verseVideoInkWhite
                      : l10n.verseVideoInkGold
                : look.isPhoto
                ? look.frame == VideoFrame.full
                      ? l10n.verseVideoFrameFull
                      : l10n.verseVideoFrameBand
                : look.font == VideoFont.mushaf
                ? l10n.verseVideoFontMushaf
                : l10n.verseVideoFontAmiri,
            onTap: () => showLookSheet(
              context,
              look: look,
              fonts: fonts,
              onChanged: _look,
            ),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSegments<VideoFamily>(
          selected: look.style.family,
          haptics: widget.haptics,
          onSelected: _family,
          options: [
            for (final family in _families)
              (family, l10n.videoFamily(family), ''),
          ],
        ),
        if (look.isPhoto) ...[
          gap,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                for (final mood in VideoMood.values)
                  GlassPill(
                    label: l10n.videoMood(mood),
                    selected: mood == look.mood,
                    onTap: () {
                      widget.haptics.selection();
                      _look(look.copyWith(mood: mood));
                    },
                  ),
              ],
            ),
          ),
        ],
        if (look.style.isOccasion) ...[
          if (occasionPassages[look.style]!.length > 1) ...[
            gap,
            GlassField(
              label: l10n.verseVideoVerse,
              value: _reference(state.passage),
              onTap: _pickPassage,
            ),
          ],
        ] else ...[
          gap,
          pair(
            GlassField(
              label: l10n.verseFrom,
              value: '$sura ${digits.format(state.first)}',
              onTap: () => _pick(first: true),
            ),
            GlassField(
              label: l10n.verseTo,
              value: '$sura ${digits.format(state.last)}',
              onTap: () => _pick(first: false),
            ),
          ),
        ],
        if (voice != null && details != null) ...[
          gap,
          pair(voice, details),
        ] else if (voice ?? details case final one?) ...[
          gap,
          one,
        ],
      ],
    );
  }
}

enum _Sound { on, choose, off }

enum _HandOver { save, share }

/// Says that a tap plays the film with its sound.
class _PlayBadge extends StatelessWidget {
  const _PlayBadge({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: Color(0x66000000),
    ),
    child: busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: SkyGlass.ink,
            ),
          )
        : const AppIcon(Icons.play_arrow_rounded, color: SkyGlass.ink),
  );
}

class _SurpriseButton extends StatelessWidget {
  const _SurpriseButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: const Color(0x3D000000),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox.square(
          dimension: 54,
          child: AppIcon(Icons.auto_awesome, color: SkyGlass.ink),
        ),
      ),
    ),
  );
}

/// In place of the controls while the film is made.
class _Progress extends StatelessWidget {
  const _Progress({required this.progress});

  /// 0 to 1.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    TextStyle style(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: size,
      fontWeight: weight,
      color: SkyGlass.ink,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.verseVideoMaking(
            context.digits.format((progress * 100).round()),
          ),
          textAlign: TextAlign.center,
          style: style(AppTextSize.body, FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            color: SkyGlass.ink,
            backgroundColor: const Color(0x3D000000),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.verseVideoKeepOpen,
            textAlign: TextAlign.center,
            style: style(AppTextSize.meta, FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
