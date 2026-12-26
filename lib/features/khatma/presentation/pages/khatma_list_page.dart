import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_page.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_actions.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Every khatma: the active one, the others under way, and the completed ones.
class KhatmaListPage extends StatefulWidget {
  const KhatmaListPage({super.key, required this.cubit, this.onRead});

  final KhatmaCubit cubit;
  final ValueChanged<int>? onRead;

  @override
  State<KhatmaListPage> createState() => _KhatmaListPageState();
}

class _KhatmaListPageState extends State<KhatmaListPage> {
  /// Opens on the finished ones when there is nothing else to show.
  late bool _completed =
      widget.cubit.state.open.isEmpty &&
      widget.cubit.state.completed.isNotEmpty;

  @override
  Widget build(BuildContext context) => BlocBuilder<KhatmaCubit, KhatmaState>(
    bloc: widget.cubit,
    builder: (context, state) {
      final l10n = context.l10n;
      final today = state.today;
      final active = [
        for (final k in state.open)
          if (k.isActive) k,
      ];
      final others = [
        for (final k in state.open)
          if (!k.isActive) k,
      ];
      Widget group(String? label, List<Khatma> khatmas) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: KhatmaGroup(
          label: label,
          children: [for (final k in khatmas) _row(context, k, today!)],
        ),
      );
      return Scaffold(
        body: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              MediaQuery.paddingOf(context).top + AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ).withBottomInset(context),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  KhatmaRoundButton(
                    icon: Icons.arrow_back,
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  KhatmaRoundButton(
                    icon: Icons.add_rounded,
                    label: l10n.khatmaNew,
                    onTap: () => startKhatma(context, widget.cubit),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              KhatmaLargeTitle(l10n.khatmaList),
              const SizedBox(height: AppSpacing.md),
              KhatmaSegments<bool>(
                options: {
                  false: l10n.khatmaOngoing,
                  true: l10n.khatmaCompleted,
                },
                selected: _completed,
                onSelected: (on) => setState(() => _completed = on),
              ),
              if (_completed)
                state.completed.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: Text(
                          l10n.khatmaNoneCompleted,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : group(null, state.completed)
              else ...[
                if (active.isNotEmpty) group(l10n.khatmaActive, active),
                if (others.isNotEmpty) group(l10n.khatmaOthers, others),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, AppSpacing.md, 18, 0),
                  child: Text(
                    l10n.khatmaListFooter,
                    style: TextStyle(
                      fontSize: AppTextSize.meta,
                      height: 1.6,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _row(BuildContext context, Khatma khatma, DayKey today) {
    final l10n = context.l10n;
    final p = KhatmaProgress.of(khatma, today);
    return KhatmaRow(
      leading: KhatmaRose(size: 68, juz: p.juz),
      title: khatmaName(context, khatma),
      subtitle: khatma.isComplete
          ? khatmaDate(context, khatma.completedDay!)
          : p.startsIn > 0
          ? l10n.khatmaStartsWhen(l10n.khatmaInDays(p.startsIn))
          : '${l10n.khatmaToday} · ${l10n.khatmaReadOf(p.readToday, p.wird)}',
      onTap: () => pushKhatmaPage<void>(
        context,
        KhatmaPage(cubit: widget.cubit, id: khatma.id, onRead: widget.onRead),
      ),
    );
  }
}
