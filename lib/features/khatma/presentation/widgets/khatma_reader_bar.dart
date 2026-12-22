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
/// A page counts once it has stayed in front of the reader for [khatmaPageDwell], and only when
/// it follows on from the khatma's own place: opening another sura does not disturb the wird.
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

  /// Pages that may have been turned too quickly to count on their own; they are counted with
  /// the page after them.
  static const reach = 2;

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
    if (!inFront) _dwell?.cancel();
  }

  @override
  void didUpdateWidget(KhatmaReaderBar old) {
    super.didUpdateWidget(old);
    if (old.place.page != widget.place.page) _restart();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _awake = state == AppLifecycleState.resumed;
    _awake ? _reload() : _dwell?.cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dwell?.cancel();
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

  void _restart() {
    _dwell?.cancel();
    if (!_inFront || !_awake || _current == null) return;
    _dwell = Timer(khatmaPageDwell, _count);
  }

  bool _follows(KhatmaProgress progress) {
    final next = progress.nextPage;
    final page = widget.place.page;
    return next != null && page >= next && page <= next + KhatmaReaderBar.reach;
  }

  Future<void> _count() async {
    final current = _current;
    if (!mounted || current == null || !_follows(current.$2)) return;
    final (khatma, before) = current;
    await _cubit.readPages(khatma.id, before.nextPage!, widget.place.page);
    if (mounted) await _celebrate(khatma.id, before);
  }

  /// Says so once, when the wird (or the whole khatma) has just been finished.
  Future<void> _celebrate(String id, KhatmaProgress before) async {
    final khatma = _cubit.state.byId(id);
    final today = _cubit.state.today;
    if (khatma == null || today == null) return;
    widget.place.setShown(_current != null);
    if (khatma.isComplete) {
      widget.place.setFocused(false);
      await pushKhatmaPage<void>(
        context,
        KhatmaPage(cubit: _cubit, id: id, fromReader: true),
      );
      return;
    }
    final after = KhatmaProgress.of(khatma, today);
    if (before.wirdDone || !after.wirdDone) return;
    final leave = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _WirdDone(after),
    );
    if (leave == true && mounted) await Navigator.of(context).maybePop();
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
        if (done && mounted) await _celebrate(khatma.id, progress);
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
      final here = _follows(p) || khatma.pages.containsKey(place.page);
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
                KhatmaRose(size: 48, juz: p.juz),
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
                          Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: scheme.onSurfaceVariant,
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

/// Today's wird is finished: said quietly, once.
class _WirdDone extends StatelessWidget {
  const _WirdDone(this.progress);

  final KhatmaProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KhatmaRose(
                size: 160,
                juz: progress.juz,
                child: AppIcon(
                  Icons.check_rounded,
                  size: 56,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              KhatmaLargeTitle(l10n.khatmaWirdDone, size: 28),
              Text(
                '${l10n.khatmaPages(progress.readToday)} · '
                '${l10n.khatmaStoppedAt((progress.nextPage ?? 605) - 1)}',
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.6, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.lg),
              KhatmaButton(
                label: l10n.khatmaOk,
                onTap: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.khatmaKeepReading),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
