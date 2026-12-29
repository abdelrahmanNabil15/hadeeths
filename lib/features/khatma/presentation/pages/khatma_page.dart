import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_list_page.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_actions.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_refresh.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// One khatma: how much of the mushaf is read, today's wird and the week. Completed, it is the
/// whole flower instead.
class KhatmaPage extends StatelessWidget {
  const KhatmaPage({
    super.key,
    required this.cubit,
    required this.id,
    this.onRead,
    this.fromReader = false,
  });

  final KhatmaCubit cubit;
  final String id;

  /// Opened over the mushaf, so leaving it goes back there and not Home.
  final bool fromReader;

  /// Opens the mushaf at a page; without it the button to read is not shown.
  final ValueChanged<int>? onRead;

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: cubit,
    child: KhatmaRefresh(
      cubit: cubit,
      child: BlocConsumer<KhatmaCubit, KhatmaState>(
        listenWhen: (previous, current) => current.notice != null,
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent ?? true) {
            showKhatmaNotice(context, state.notice!);
          }
        },
        builder: (context, state) {
          final khatma = state.byId(id);
          final today = state.today;
          if (khatma == null || today == null) {
            return Scaffold(
              appBar: AppBar(),
              body: state.status == KhatmaStatus.loading
                  ? const LoadingView()
                  : const SizedBox.shrink(),
            );
          }
          final progress = KhatmaProgress.of(khatma, today);
          return khatma.isComplete
              ? _Completed(
                  khatma: khatma,
                  progress: progress,
                  fromReader: fromReader,
                )
              : _Ongoing(
                  khatma: khatma,
                  progress: progress,
                  catchUp: KhatmaCatchUp.of(khatma, progress, today),
                  others: state.khatmas.length - 1,
                  onRead: onRead,
                );
        },
      ),
    ),
  );
}

enum _Option { activate, rename, end, reached, add, delete }

class _Ongoing extends StatelessWidget {
  const _Ongoing({
    required this.khatma,
    required this.progress,
    required this.catchUp,
    required this.others,
    required this.onRead,
  });

  final Khatma khatma;
  final KhatmaProgress progress;
  final KhatmaCatchUp? catchUp;
  final int others;
  final ValueChanged<int>? onRead;

  Future<void> _choose(BuildContext context, _Option option) async {
    final cubit = context.read<KhatmaCubit>();
    switch (option) {
      case _Option.activate:
        await cubit.activate(khatma.id);
      case _Option.rename:
        await renameKhatma(context, cubit, khatma);
      case _Option.end:
        await changeKhatmaEnd(context, cubit, khatma);
      case _Option.reached:
        await reachedKhatmaPage(context, cubit, khatma);
      case _Option.add:
        await startKhatma(context, cubit);
      case _Option.delete:
        final navigator = Navigator.of(context);
        if (await deleteKhatma(context, cubit, khatma)) navigator.pop();
    }
  }

  Future<void> _menu(BuildContext context) async {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final button = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final at = button.localToGlobal(Offset.zero, ancestor: overlay);
    PopupMenuItem<_Option> item(_Option value, String label, {Color? color}) =>
        PopupMenuItem(
          value: value,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppTextSize.body,
              fontWeight: FontWeight.w600,
              color: color ?? scheme.onSurface,
            ),
          ),
        );
    final option = await showMenu<_Option>(
      context: context,
      position: RelativeRect.fromRect(
        at.translate(0, button.size.height + 6) & button.size,
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      items: [
        if (!khatma.isActive) item(_Option.activate, l10n.khatmaMakeActive),
        item(_Option.rename, l10n.khatmaRename),
        item(_Option.end, l10n.khatmaChangeEnd),
        item(_Option.reached, l10n.khatmaReached),
        item(_Option.add, l10n.khatmaNew),
        const PopupMenuDivider(),
        item(_Option.delete, l10n.khatmaDelete, color: scheme.error),
      ],
    );
    if (option != null && context.mounted) await _choose(context, option);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<KhatmaCubit>();
    final scheme = Theme.of(context).colorScheme;
    final next = progress.nextPage;
    final read = onRead;
    final canRead = read != null && next != null;
    final p = progress;
    return Scaffold(
      body: Stack(
        children: [
          ContentWidth(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                MediaQuery.paddingOf(context).top + AppSpacing.sm,
                AppSpacing.lg,
                canRead ? 92 : AppSpacing.xl,
              ).withBottomInset(context),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    KhatmaRoundButton(
                      icon: Icons.arrow_back,
                      label: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    Builder(
                      builder: (context) => KhatmaRoundButton(
                        icon: Icons.tune,
                        label: l10n.khatmaOptions,
                        onTap: () => _menu(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                KhatmaLargeTitle(khatmaName(context, khatma)),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: KhatmaRose(
                    size: 264,
                    juz: p.juz,
                    child: Column(
                      children: [
                        Text(
                          '${p.percent}%',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontFamily: AppFonts.editorial,
                            fontSize: 42,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.khatmaJuzOf(p.juzDone),
                          style: TextStyle(
                            fontSize: AppTextSize.meta,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (catchUp case final catchUp?) ...[
                  KhatmaGroup(
                    children: [
                      KhatmaRow(
                        leading: AppIcon(Icons.history, color: scheme.primary),
                        title: l10n.khatmaAdjustTitle,
                        subtitle: khatmaBehind(context, catchUp),
                        onTap: () =>
                            adjustKhatma(context, cubit, khatma, catchUp),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                KhatmaGroup(children: [_Today(khatma, p)]),
                const SizedBox(height: AppSpacing.md),
                KhatmaGroup(
                  children: [
                    KhatmaRow(
                      title: l10n.khatmaEnds,
                      value: p.daysLeft == 0
                          ? khatmaDate(context, khatma.endDay)
                          : '${khatmaDate(context, khatma.endDay)} · '
                                '${l10n.khatmaInDays(p.daysLeft - 1)}',
                    ),
                    if (others > 0)
                      KhatmaRow(
                        title: l10n.khatmaOthers,
                        value: '$others',
                        onTap: () => pushKhatmaPage<void>(
                          context,
                          KhatmaListPage(cubit: cubit, onRead: onRead),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (canRead)
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.contentMaxWidth,
                  ),
                  child: KhatmaButton(
                    label: l10n.khatmaContinue(next),
                    onTap: () => read(next),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Today's wird, and the week it is in.
class _Today extends StatelessWidget {
  const _Today(this.khatma, this.progress);

  final Khatma khatma;
  final KhatmaProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final p = progress;
    final quiet = TextStyle(
      fontSize: AppTextSize.meta,
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    final letters = l10n.khatmaWeekLetters.split(',');
    final names = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              children: [
                Text(
                  p.startsIn > 0
                      ? l10n.khatmaStartsWhen(l10n.khatmaInDays(p.startsIn))
                      : p.wirdDone
                      ? l10n.khatmaWirdDone
                      : l10n.khatmaToday,
                  style: const TextStyle(
                    fontSize: AppTextSize.heading,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  p.startsIn > 0
                      ? l10n.khatmaExtendHint(l10n.khatmaPages(p.wird))
                      : l10n.khatmaReadOf(p.readToday, p.wird),
                  style: quiet,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          KhatmaBar(p.wirdShare),
          if (khatma.byPrayer && !p.wirdDone) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.khatmaAfterPrayer(l10n.khatmaPages((p.wird / 5).ceil())),
              style: quiet,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < p.week.length; i++)
                Semantics(
                  label:
                      '${names.formatMediumDate(p.week[i].day.date)}: '
                      '${(p.week[i].share * 100).floor()}%',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.4,
                        child: Text(
                          letters[i],
                          style: quiet.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _DayRing(p.week[i].share),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayRing extends StatelessWidget {
  const _DayRing(this.share);

  final double share;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = share == 1;
    return SizedBox.square(
      dimension: 28,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: share,
            strokeWidth: 3.5,
            strokeCap: StrokeCap.round,
            color: done ? scheme.primary : AppColors.of(context).gold,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
          if (done)
            Center(
              child: AppIcon(
                Icons.check_rounded,
                size: 15,
                color: scheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}

/// Every petal sewn, on the tent's own green.
class _Completed extends StatelessWidget {
  const _Completed({
    required this.khatma,
    required this.progress,
    required this.fromReader,
  });

  final bool fromReader;

  final Khatma khatma;
  final KhatmaProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<KhatmaCubit>();
    final cloth = ClothColors.of(context);
    final days = daysBetween(khatma.startDay, khatma.completedDay!) + 1;
    return Scaffold(
      backgroundColor: cloth.ground,
      // The ground is dark in both themes, so the clock above it is light.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              MediaQuery.paddingOf(context).top + AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ).withBottomInset(context),
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: KhatmaRoundButton(
                  icon: Icons.close_rounded,
                  label: MaterialLocalizations.of(context).closeButtonLabel,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: KhatmaRose(
                  size: 240,
                  juz: progress.juz,
                  child: Text(
                    '604',
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 50,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: cloth.cream,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  l10n.khatmaDone,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.editorial,
                    fontSize: 40,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: cloth.cream,
                  ),
                ),
              ),
              Text(
                '${khatmaName(context, khatma)}\n'
                '${l10n.khatmaTook(l10n.khatmaDays(days < 1 ? 1 : days))}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextSize.heading,
                  height: 1.7,
                  fontWeight: FontWeight.w600,
                  color: cloth.cream,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              // What a Companion did on completing the Quran. It gives no words for the dua, and
              // none are offered here: no wording for it is established from the Prophet.
              MergeSemantics(
                child: Column(
                  children: [
                    Text(
                      l10n.khatmaAnas,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.editorial,
                        fontSize: 22,
                        height: 1.8,
                        color: cloth.cream,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.khatmaAnasSource,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        height: 1.6,
                        color: cloth.cream,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              KhatmaButton(
                label: l10n.khatmaNew,
                color: cloth.ochre,
                ink: cloth.onOchre,
                onTap: () async {
                  final navigator = Navigator.of(context);
                  if (await startKhatma(context, cubit)) navigator.pop();
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: cloth.cream,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => fromReader
                    ? Navigator.of(context).pop()
                    : Navigator.of(context).popUntil((route) => route.isFirst),
                child: Text(fromReader ? l10n.khatmaOk : l10n.khatmaBackHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
