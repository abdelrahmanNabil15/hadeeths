import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/animated_state_switcher.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_tile.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/sura_lookup.dart';
import 'package:mynewapp/features/quran/presentation/pages/quran_bookmarks_page.dart';
import 'package:mynewapp/features/quran/presentation/pages/quran_search_page.dart';
import 'package:mynewapp/features/quran/presentation/pages/sura_reader_page.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/quran/presentation/widgets/riwaya_in_use.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The Quran section: continue reading, bookmarks, search, go to a verse, and the list of suras.
/// If the verified text is not in this build, it says so and shows nothing else.
class QuranPage extends StatelessWidget {
  const QuranPage({
    super.key,
    required this.source,
    this.lines,
    this.riwayat,
    this.userData,
    this.content,
    this.features = const FeatureFlags(),
    this.audioPlayerFactory,
    this.openRequests,
  });

  final QuranSource source;

  /// The 15-line mushaf's lines; without them the reader runs each page as one paragraph.
  final MushafLinesSource? lines;

  /// The readings other than Hafs; offered with `features.quranRiwayat`.
  final RiwayaSource? riwayat;
  final QuranUserData? userData;

  /// Translation, tafsir and recitation-audio content; `null` when none of its flags is on.
  final QuranContentRepository? content;

  /// Which of [content]'s features the reader should actually offer
  /// (`quranTranslations`, `quranTafsir`, `quranAudio`).
  final FeatureFlags features;

  /// Builds a fresh audio player for the reader's mini player; `null` when `quranAudio` is off.
  final QuranAudioPlayer Function()? audioPlayerFactory;

  /// A place to open the reader at, asked for from elsewhere in the app ("continue reading" on
  /// the home section). Taken (set back to null) once the reader opens there.
  final ValueNotifier<VerseRef?>? openRequests;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QuranCubit(
        source: source,
        lines: lines,
        riwayat: riwayat,
        userData: userData,
        content: content,
        features: features,
        audioPlayerFactory: audioPlayerFactory,
      )..load(),
      // Once the section knows where the reader stopped, that page's fonts are fetched ahead, so
      // "continue reading" opens straight into the printed script.
      child: BlocListener<QuranCubit, QuranState>(
        listenWhen: (previous, current) =>
            previous.status != QuranStatus.ready &&
            current.status == QuranStatus.ready,
        listener: (context, state) {
          final fonts = MushafFontsScope.maybeOf(context);
          final last = state.lastRead;
          if (fonts == null) return;
          warmMushafFonts(
            fonts,
            page: last == null ? null : state.lines?.pageOf(last),
          );
        },
        // Reading: the saved place moves on to another verse. Counted once per sura per day.
        child: BlocListener<QuranCubit, QuranState>(
          listenWhen: (previous, current) =>
              previous.status == QuranStatus.ready &&
              previous.lastRead != null &&
              current.lastRead != null &&
              previous.lastRead != current.lastRead,
          listener: (context, state) => ReviewScope.maybeOf(
            context,
          )?.recordAction('quran:${state.lastRead!.sura}'),
          child: _OpenRequests(
            requests: openRequests,
            child: Scaffold(
              appBar: AppBar(title: Text(context.l10n.navQuran)),
              body: BlocBuilder<QuranCubit, QuranState>(
                builder: (context, state) => AnimatedStateSwitcher(
                  child: switch (state.status) {
                    QuranStatus.loading => const LoadingView(
                      key: ValueKey('loading'),
                    ),
                    QuranStatus.unavailable => EmptyView(
                      key: const ValueKey('unavailable'),
                      message: context.l10n.quranUnavailable,
                      icon: Icons.menu_book_outlined,
                    ),
                    QuranStatus.ready => _Index(
                      key: const ValueKey('ready'),
                      state: state,
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the reader at each place asked for through [requests], once the section is ready.
class _OpenRequests extends StatefulWidget {
  const _OpenRequests({required this.requests, required this.child});

  final ValueNotifier<VerseRef?>? requests;
  final Widget child;

  @override
  State<_OpenRequests> createState() => _OpenRequestsState();
}

class _OpenRequestsState extends State<_OpenRequests> {
  @override
  void initState() {
    super.initState();
    widget.requests?.addListener(_take);
    // A request made before the section was first built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _take());
  }

  @override
  void dispose() {
    widget.requests?.removeListener(_take);
    super.dispose();
  }

  void _take() {
    final requests = widget.requests;
    final place = requests?.value;
    if (place == null || !mounted) return;
    if (context.read<QuranCubit>().state.status != QuranStatus.ready) return;
    requests!.value = null;
    openSura(context, place.sura, verse: place.verse);
  }

  @override
  Widget build(BuildContext context) => BlocListener<QuranCubit, QuranState>(
    listenWhen: (previous, current) =>
        previous.status != QuranStatus.ready &&
        current.status == QuranStatus.ready,
    listener: (_, _) => _take(),
    child: widget.child,
  );
}

class _Index extends StatefulWidget {
  const _Index({super.key, required this.state});

  final QuranState state;

  @override
  State<_Index> createState() => _IndexState();
}

class _IndexState extends State<_Index> {
  final _filter = TextEditingController();
  final _filterFocus = FocusNode();

  @override
  void dispose() {
    _filter.dispose();
    _filterFocus.dispose();
    super.dispose();
  }

  QuranState get state => widget.state;

  /// Leaves the search field before a page opens over it: a field still in focus would bring the
  /// keyboard back up on return.
  void _openSura(BuildContext context, int sura, {int verse = 1}) {
    _filterFocus.unfocus();
    openSura(context, sura, verse: verse);
  }

  void _push(BuildContext context, Widget page) {
    _filterFocus.unfocus();
    final cubit = context.read<QuranCubit>();
    Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: page),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RiwayaInUseBuilder(
    source: riwayatOf(context.read<QuranCubit>()),
    builder: _list,
  );

  Widget _list(BuildContext context, RiwayaInUse inUse) {
    final l10n = context.l10n;
    final digits = context.digits;
    final text = state.text!;
    final last = state.lastRead;
    final suras = filterSuras(_filter.text, suraTotal: text.suraTotal);
    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
        children: [
          if (last != null) ...[
            AppTile(
              emphasized: true,
              pressFeedback: true,
              title: l10n.quranContinue,
              trailingText: continueAt(context, last, inUse),
              onTap: () => _openSura(context, last.sura, verse: last.verse),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppTile(
            pressFeedback: true,
            title: l10n.quranSearchHint,
            onTap: () => _push(context, const QuranSearchPage()),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTile(
            pressFeedback: true,
            title: l10n.quranBookmarks,
            trailingText: digits.format(state.bookmarks.length),
            onTap: () => _push(context, const QuranBookmarksPage()),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTile(
            pressFeedback: true,
            title: l10n.quranJump,
            onTap: () {
              _filterFocus.unfocus();
              showGoToVerse(context);
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeading(l10n.quranSurasHeading),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _filter,
            focusNode: _filterFocus,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.quranFilterHint,
              prefixIcon: const AppIcon(Icons.search),
              suffixIcon: _filter.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.searchClear,
                      icon: const AppIcon(Icons.close),
                      onPressed: () => setState(_filter.clear),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          if (suras.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.quranFilterNone,
                  textAlign: TextAlign.center,
                  style: AppTypography.of(context).meta,
                ),
              ),
            ),
          for (final s in suras) ...[
            AppTile(
              title: '${digits.format(s)}. ${suraName(context, s)}',
              trailingText: l10n
                  .quranVerses(
                    inUse.riwaya == QuranRiwaya.hafs
                        ? text.versesIn(s)
                        : inUse.versesIn(s),
                  )
                  .replaceAllMapped(
                    RegExp(r'\d+'),
                    (m) => digits.format(int.parse(m[0]!)),
                  ),
              onTap: () => _openSura(context, s),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.quranCredit, style: AppTypography.of(context).meta),
        ],
      ),
    );
  }
}

/// Asks for a sura and a verse, by the count of the reading in use, then opens the reader there.
Future<void> showGoToVerse(BuildContext context) async {
  final cubit = context.read<QuranCubit>();
  final text = cubit.state.text!;
  final source = riwayatOf(cubit);
  final inUse = await loadRiwayaInUse(
    source,
    source == null
        ? QuranRiwaya.hafs
        : context.read<SettingsCubit>().state.quranRiwaya,
  );
  if (!context.mounted) return;
  final place = await showDialog<VerseRef>(
    context: context,
    builder: (_) => _GoToVerseDialog(
      suraTotal: text.suraTotal,
      versesIn: inUse.riwaya == QuranRiwaya.hafs
          ? text.versesIn
          : inUse.versesIn,
    ),
  );
  if (place != null && context.mounted) {
    final at = inUse.placeOf(place.sura, place.verse);
    openSura(context, at.sura, verse: at.verse);
  }
}

/// Owns its text fields, so they live exactly as long as the dialog (including its closing
/// animation).
class _GoToVerseDialog extends StatefulWidget {
  const _GoToVerseDialog({required this.suraTotal, required this.versesIn});

  final int suraTotal;
  final int Function(int sura) versesIn;

  @override
  State<_GoToVerseDialog> createState() => _GoToVerseDialogState();
}

class _GoToVerseDialogState extends State<_GoToVerseDialog> {
  final _suraField = TextEditingController();
  final _verseField = TextEditingController();

  @override
  void dispose() {
    _suraField.dispose();
    _verseField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Accepts digits typed on an Arabic or Persian keyboard as well as Western ones.
    final check = checkGoTo(
      suraText: _suraField.text,
      verseText: _verseField.text,
      suraTotal: widget.suraTotal,
      versesIn: widget.versesIn,
    );
    final sura = check.sura;
    final validSura = sura != null;
    final max = check.verseCount;
    final valid = check.valid;
    return AlertDialog(
      title: Text(l10n.quranJump),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _suraField,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.quranJumpSura,
              helperText: sura == null ? null : suraName(context, sura),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _verseField,
            keyboardType: TextInputType.number,
            enabled: validSura,
            decoration: InputDecoration(
              labelText: max == null
                  ? l10n.quranJumpVerseLabel
                  : l10n.quranJumpVerse(context.digits.format(max)),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.notNow),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(VerseRef(sura!, check.verse))
              : null,
          child: Text(l10n.quranGo),
        ),
      ],
    );
  }
}
