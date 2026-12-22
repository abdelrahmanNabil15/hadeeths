import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_sheet.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_page.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_actions.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/features/quran/presentation/reader_companion.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The active khatma under the mushaf page: today's wird, counted as the pages are read.
///
/// Nothing has to be pressed. Reading on from the khatma's own place, a page counts when it is
/// turned, or once it has stayed in front of the reader for [khatmaPageDwell]; pages turned too
/// quickly count with the one after them. Opening another sura does not disturb the wird.
class KhatmaReaderBar extends StatefulWidget {
  const KhatmaReaderBar({
    super.key,
    required this.repository,
    required this.place,
    this.clock = const SystemClock(),
  });

  final KhatmaRepository repository;
  final ReaderPlace place;
  final Clock clock;

  /// How far past the khatma's place the mushaf may be opened and still be taken as reading on.
  static const reach = 2;

  /// The most pages that count at once. Beyond it the reader was only looking through the mushaf.
  static const most = 20;

  @override
  State<KhatmaReaderBar> createState() => _KhatmaReaderBarState();
}

enum _ReaderOption { reached, goTo }

class _KhatmaReaderBarState extends State<KhatmaReaderBar>
    with WidgetsBindingObserver {
  late final KhatmaCubit _cubit = KhatmaCubit(
    repository: widget.repository,
    clock: widget.clock,
  );
  Timer? _dwell;
  Timer? _glance;

  /// The page in front has been open for [khatmaPageGlance].
  bool _seen = false;

  /// The pages have been turned one by one from the khatma's place to the one in front.
  bool _onward = false;
  bool _inFront = false;
  bool _awake = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inFront =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (inFront && !_inFront) _reload();
    _inFront = inFront;
    if (!inFront) _stop();
  }

  @override
  void didUpdateWidget(KhatmaReaderBar old) {
    super.didUpdateWidget(old);
    final from = old.place.page;
    final to = widget.place.page;
    if (from == to) return;
    if (to == from + 1 && _seen && _onward) _count(from);
    if ((to - from).abs() != 1) _onward = false;
    _restart();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _awake = state == AppLifecycleState.resumed;
    _awake ? _reload() : _stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _cubit.close();
    super.dispose();
  }

  Future<void> _reload() async {
    await _cubit.load();
    if (!mounted) return;
    widget.place.setShown(_current != null);
    _restart();
  }

  /// The active khatma and where it stands, once its first day has come.
  (Khatma, KhatmaProgress)? get _current {
    final state = _cubit.state;
    final khatma = state.active;
    final today = state.today;
    if (khatma == null || today == null) return null;
    final progress = KhatmaProgress.of(khatma, today);
    return progress.startsIn > 0 ? null : (khatma, progress);
  }

  void _stop() {
    _dwell?.cancel();
    _glance?.cancel();
    _seen = false;
  }

  void _restart() {
    _stop();
    final current = _current;
    if (!_inFront || !_awake || current == null) return;
    if (_follows(current.$2)) _onward = true;
    _glance = Timer(khatmaPageGlance, () => _seen = true);
    _dwell = Timer(khatmaPageDwell, () => _count(widget.place.page));
  }

  bool _follows(KhatmaProgress progress) {
    final next = progress.nextPage;
    final page = widget.place.page;
    return next != null && page >= next && page <= next + KhatmaReaderBar.reach;
  }

  bool _willCount(KhatmaProgress progress, int page) {
    final next = progress.nextPage;
    return _onward &&
        next != null &&
        page >= next &&
        page - next < KhatmaReaderBar.most;
  }

  /// Counts everything from the khatma's place up to [page].
  Future<void> _count(int page) async {
    final current = _current;
    if (!mounted || current == null) return;
    final (khatma, progress) = current;
    if (!_willCount(progress, page)) return;
    await _cubit.readPages(khatma.id, progress.nextPage!, page);
    if (mounted) await _celebrate(khatma.id);
  }

  /// Opens the finished flower when the whole khatma has just been read. A finished wird is only
  /// said on the bar: nothing comes between the reader and the page.
  Future<void> _celebrate(String id) async {
    final khatma = _cubit.state.byId(id);
    if (khatma == null) return;
    widget.place.setShown(_current != null);
    if (!khatma.isComplete) return;
    widget.place.setFocused(false);
    await pushKhatmaPage<void>(
      context,
      KhatmaPage(cubit: _cubit, id: id, fromReader: true),
    );
  }

  Future<void> _options(Khatma khatma, KhatmaProgress progress) async {
    final l10n = context.l10n;
    final page = widget.place.page;
    final next = progress.nextPage;
    final option = await showOptionsSheet<_ReaderOption>(
      context,
      title: khatmaName(context, khatma),
      options: [
        if (next != null && page >= next)
          SheetOption(
            value: _ReaderOption.reached,
            label: l10n.khatmaReachedHere,
            icon: Icons.check_rounded,
          ),
        if (next != null && page != next)
          SheetOption(
            value: _ReaderOption.goTo,
            label: l10n.khatmaGoToPlace(next),
            icon: Icons.menu_book_outlined,
          ),
      ],
    );
    if (!mounted) return;
    switch (option) {
      case _ReaderOption.reached:
        final done = await markKhatmaReached(context, _cubit, khatma, page);
        if (done && mounted) await _celebrate(khatma.id);
      case _ReaderOption.goTo:
        widget.place.goTo(next!);
      case null:
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<KhatmaCubit, KhatmaState>(
    bloc: _cubit,
    listenWhen: (previous, current) => current.notice != null,
    listener: (context, state) => showKhatmaNotice(context, state.notice!),
    builder: (context, state) {
      final current = _current;
      if (current == null) return const SizedBox.shrink();
      final l10n = context.l10n;
      final place = widget.place;
      if (place.focused) {
        return Align(
          alignment: AlignmentDirectional.centerEnd,
          child: KhatmaRoundButton(
            icon: Icons.visibility_outlined,
            label: l10n.khatmaShowBar,
            onTap: () => place.setFocused(false),
          ),
        );
      }
      final (khatma, p) = current;
      final scheme = Theme.of(context).colorScheme;
      final here =
          _follows(p) ||
          _willCount(p, place.page) ||
          khatma.pages.containsKey(place.page);
      final String line;
      if (!here) {
        line = l10n.khatmaYourPlace(p.nextPage!);
      } else if (p.wirdDone) {
        line = l10n.khatmaWirdDone;
      } else {
        line =
            '${l10n.khatmaReadOf(p.readToday, p.wird)} · '
            '${l10n.khatmaLeft(p.leftToday)}';
      }
      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: AppShadows.soft(scheme),
        ),
        child: SizedBox(
          height: ReaderCompanionScope.height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              children: [
                KhatmaRose(
                  size: 48,
                  juz: p.juz,
                  child: p.wirdDone
                      ? AppIcon(Icons.check_rounded, color: scheme.primary)
                      : null,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: MergeSemantics(
                    // The bar is as tall as the navigation bar it stands in for, so its words
                    // grow only as far as they fit; the khatma's own page has them in full size.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            khatmaName(context, khatma),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          Semantics(
                            // Read aloud when the wird is finished.
                            liveRegion: p.wirdDone,
                            child: Text(
                              line,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.khatmaFocus,
                  icon: const AppIcon(Icons.visibility_outlined),
                  onPressed: () => place.setFocused(true),
                ),
                IconButton(
                  tooltip: l10n.khatmaOptions,
                  icon: const AppIcon(Icons.tune),
                  onPressed: () => _options(khatma, p),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
