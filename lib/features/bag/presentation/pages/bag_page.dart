import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/bag/presentation/state/bag_cubit.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_daily_view.dart';
import 'package:mynewapp/features/bag/presentation/widgets/bag_picker_view.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The Ramadan bag: pick one to three habits, then tick each one with a tap. It carries no
/// religious text, only the user's own habits.
class BagPage extends StatelessWidget {
  const BagPage({
    super.key,
    required this.repository,
    this.clock = const SystemClock(),
    this.daysToRamadan,
  });

  final BagRepository repository;
  final Clock clock;
  final BagDaysToRamadan? daysToRamadan;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BagCubit(
        repository: repository,
        clock: clock,
        daysToRamadan: daysToRamadan,
      )..load(),
      child: const _BagScaffold(),
    );
  }
}

class _BagScaffold extends StatefulWidget {
  const _BagScaffold();

  @override
  State<_BagScaffold> createState() => _BagScaffoldState();
}

class _BagScaffoldState extends State<_BagScaffold> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<BagCubit, BagState>(
      listenWhen: (previous, current) =>
          !previous.saveFailed && current.saveFailed,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.bagSaveFailed))),
      builder: (context, state) {
        final snapshot = state.snapshot;
        final picking =
            state.status == BagStatus.ready &&
            snapshot != null &&
            (!snapshot.hasPlan || _editing);
        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              l10n.ramadanBagTitle,
              style: const TextStyle(
                fontSize: AppTextSize.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              if (state.status == BagStatus.ready &&
                  snapshot != null &&
                  snapshot.hasPlan &&
                  !_editing)
                IconButton(
                  tooltip: l10n.bagEdit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => setState(() => _editing = true),
                ),
            ],
          ),
          body: switch (state.status) {
            BagStatus.loading => const LoadingView(),
            BagStatus.unavailable => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(l10n.bagUnavailable, textAlign: TextAlign.center),
              ),
            ),
            BagStatus.ready =>
              picking
                  ? BagPickerView(
                      key: ValueKey(_editing),
                      initial: snapshot.hasPlan
                          ? snapshot.enabled.toSet()
                          : {BagHabit.wird, BagHabit.prayerOnTime},
                      editing: snapshot.hasPlan,
                      onDone: (habits) async {
                        await context.read<BagCubit>().chooseHabits(habits);
                        if (mounted) setState(() => _editing = false);
                      },
                    )
                  : BagDailyView(state: state),
          },
        );
      },
    );
  }
}
