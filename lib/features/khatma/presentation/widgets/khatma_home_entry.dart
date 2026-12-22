import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_list_page.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_page.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_actions.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The khatma on Home: an invitation to start one, then today's wird of the active one.
class KhatmaHomeEntry extends StatefulWidget {
  const KhatmaHomeEntry({
    super.key,
    required this.repository,
    this.clock = const SystemClock(),
    this.seasonOf,
    this.lastReadPage,
    this.onRead,
  });

  final KhatmaRepository repository;
  final Clock clock;
  final KhatmaSeasonOf? seasonOf;
  final LastReadPage? lastReadPage;

  /// Opens the mushaf at a page.
  final ValueChanged<int>? onRead;

  @override
  State<KhatmaHomeEntry> createState() => _KhatmaHomeEntryState();
}

class _KhatmaHomeEntryState extends State<KhatmaHomeEntry>
    with WidgetsBindingObserver {
  late final KhatmaCubit _cubit = KhatmaCubit(
    repository: widget.repository,
    clock: widget.clock,
    seasonOf: widget.seasonOf,
    lastReadPage: widget.lastReadPage,
  );
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Home is shown again: pages may have been read, or the day may have changed.
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) _cubit.load();
    _shown = shown;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _cubit.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit.close();
    super.dispose();
  }

  void _open(String id) => pushKhatmaPage<void>(
    context,
    KhatmaPage(cubit: _cubit, id: id, onRead: widget.onRead),
  );

  Future<void> _start() async {
    if (!await startKhatma(context, _cubit) || !mounted) return;
    final active = _cubit.state.active;
    if (active != null) _open(active.id);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<KhatmaCubit, KhatmaState>(
    bloc: _cubit,
    builder: (context, state) {
      if (state.status != KhatmaStatus.ready) return const SizedBox.shrink();
      final khatma = state.active;
      return khatma == null
          ? _card(
              rose: const KhatmaRose.empty(size: 88),
              title: context.l10n.khatmaStart,
              line: context.l10n.khatmaStartHint,
              onTap: _start,
              // The finished ones stay within reach when none is being read.
              button: state.khatmas.isEmpty
                  ? null
                  : TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => pushKhatmaPage<void>(
                        context,
                        KhatmaListPage(cubit: _cubit, onRead: widget.onRead),
                      ),
                      child: Text(context.l10n.khatmaList),
                    ),
            )
          : _wird(khatma, KhatmaProgress.of(khatma, state.today!));
    },
  );

  Widget _wird(Khatma khatma, KhatmaProgress p) {
    final l10n = context.l10n;
    final next = p.nextPage;
    final read = widget.onRead;
    return _card(
      rose: KhatmaRose(size: 88, juz: p.juz),
      title: khatmaName(context, khatma),
      line: p.startsIn > 0
          ? l10n.khatmaStartsWhen(l10n.khatmaInDays(p.startsIn))
          : p.wirdDone
          ? l10n.khatmaWirdDone
          : '${l10n.khatmaToday} · ${l10n.khatmaReadOf(p.readToday, p.wird)}',
      share: p.startsIn > 0 ? null : p.wirdShare,
      onTap: () => _open(khatma.id),
      button: read == null || next == null || p.startsIn > 0
          ? null
          : KhatmaButton(
              label: l10n.khatmaContinueShort,
              onTap: () => read(next),
            ),
    );
  }

  Widget _card({
    required Widget rose,
    required String title,
    required String line,
    required VoidCallback onTap,
    double? share,
    Widget? button,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      rose,
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppFonts.editorial,
                                fontSize: 24,
                                height: 1.4,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(
                              line,
                              style: TextStyle(
                                fontSize: AppTextSize.meta,
                                height: 1.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (share != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              KhatmaBar(share),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (button != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: button,
            ),
        ],
      ),
    );
  }
}
