import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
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
          ? KhatmaCard(
              middle: const KhatmaRose.empty(size: KhatmaCard.mark),
              title: context.l10n.khatmaStart,
              line: context.l10n.khatmaStartHint,
              onTap: _start,
              // The finished ones stay within reach when none is being read.
              action: state.khatmas.isEmpty ? null : context.l10n.khatmaList,
              quiet: true,
              onAction: () => pushKhatmaPage<void>(
                context,
                KhatmaListPage(cubit: _cubit, onRead: widget.onRead),
              ),
            )
          : _wird(khatma, KhatmaProgress.of(khatma, state.today!));
    },
  );

  Widget _wird(Khatma khatma, KhatmaProgress p) {
    final l10n = context.l10n;
    final next = p.nextPage;
    final read = widget.onRead;
    final waiting = p.startsIn > 0;
    return KhatmaCard(
      middle: waiting
          ? KhatmaRose(size: KhatmaCard.mark, juz: p.juz)
          : p.wirdDone
          ? AppIcon(
              Icons.check_rounded,
              size: 30,
              color: Theme.of(context).colorScheme.primary,
            )
          : KhatmaRingCount(p.readToday, p.wird),
      share: waiting ? null : p.wirdShare,
      title: khatmaName(context, khatma),
      line: waiting
          ? l10n.khatmaStartsWhen(l10n.khatmaInDays(p.startsIn))
          : p.wirdDone
          ? l10n.khatmaWirdDone
          : l10n.khatmaLeftToday(l10n.khatmaLeft(p.leftToday)),
      onTap: () => _open(khatma.id),
      action: read == null || next == null || waiting ? null : l10n.khatmaGo,
      actionLabel: l10n.khatmaContinueShort,
      quiet: p.wirdDone,
      onAction: () => read!(next!),
    );
  }
}

/// The pages read today, large in the middle of the ring; read aloud as "3 of 21".
class KhatmaRingCount extends StatelessWidget {
  const KhatmaRingCount(this.read, this.wird, {super.key});

  final int read;
  final int wird;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.khatmaReadOf(read, wird),
    excludeSemantics: true,
    // The ring keeps its size, so the number fits it whatever the text size.
    child: SizedBox.square(
      dimension: KhatmaCard.mark * 0.6,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$read',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    ),
  );
}

/// One low row, as a widget on an iOS home screen: today's wird as a ring with the pages read in
/// it, the khatma's name and what is left, and a small capsule to go on reading. The row itself
/// opens the khatma.
class KhatmaCard extends StatelessWidget {
  const KhatmaCard({
    super.key,
    required this.middle,
    required this.title,
    required this.line,
    required this.onTap,
    this.share,
    this.action,
    this.actionLabel,
    this.onAction,
    this.quiet = false,
  });

  /// In the ring, or the flower in its place.
  final Widget middle;

  /// How much of today's wird is read, 0 to 1; without it there is no ring.
  final double? share;
  final String title;
  final String line;
  final VoidCallback onTap;

  /// The capsule's word, and what a screen reader says for it.
  final String? action;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// A tinted capsule instead of a filled one, when it is not the thing to do next.
  final bool quiet;

  /// The size of the ring, and so nearly of the row.
  static const mark = 60.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final stacked = khatmaStacks(context);
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(26),
      side: dark
          ? BorderSide(color: scheme.outlineVariant, width: AppBorders.hairline)
          : BorderSide.none,
    );
    final capsule = action == null
        ? null
        : Semantics(
            label: actionLabel ?? action,
            button: true,
            excludeSemantics: true,
            onTap: onAction,
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(72, 36),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                tapTargetSize: MaterialTapTargetSize.padded,
                shape: const StadiumBorder(),
                backgroundColor: quiet
                    ? scheme.primaryContainer
                    : scheme.primary,
                foregroundColor: quiet
                    ? scheme.onPrimaryContainer
                    : scheme.onPrimary,
                textStyle: const TextStyle(
                  fontFamily: AppFonts.ui,
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(action!),
            ),
          );
    final row = Row(
      children: [
        SizedBox.square(
          dimension: mark,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (share != null)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: CircularProgressIndicator(
                        value: share,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ),
              middle,
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: stacked ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                line,
                style: TextStyle(
                  fontSize: AppTextSize.meta,
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: dark ? null : AppShadows.soft(scheme),
      ),
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      row,
                      if (capsule != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        capsule,
                      ],
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: row),
                      if (capsule != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        capsule,
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
