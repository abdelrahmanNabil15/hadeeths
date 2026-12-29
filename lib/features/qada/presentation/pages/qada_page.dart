import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/qada/presentation/widgets/qada_plan_view.dart';
import 'package:mynewapp/features/qada/presentation/widgets/qada_setup_view.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// A counter for the days of Ramadan still to make up: enter how many, then log each day made up
/// with one tap. It carries no ruling or advice about fasting, only the count.
class QadaPage extends StatelessWidget {
  const QadaPage({
    super.key,
    required this.repository,
    this.clock = const SystemClock(),
    this.nextRamadanDays,
    this.reminders,
  });

  final QadaRepository repository;
  final Clock clock;
  final NextRamadanDays? nextRamadanDays;

  /// The weekly reminder; the switch is not offered without it.
  final QadaReminders? reminders;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QadaCubit(
        repository: repository,
        clock: clock,
        nextRamadanDays: nextRamadanDays,
        reminders: reminders,
      )..load(),
      child: BlocConsumer<QadaCubit, QadaState>(
        listenWhen: (previous, current) =>
            !previous.saveFailed && current.saveFailed,
        listener: (context, state) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.qadaSaveFailed))),
        builder: (context, state) => switch (state.status) {
          QadaStatus.loading => TentScaffold(
            title: context.l10n.qadaTitle,
            tent: qadaSetupTent,
            children: const [SizedBox(height: 240, child: LoadingView())],
          ),
          QadaStatus.unavailable => TentScaffold(
            title: context.l10n.qadaTitle,
            tent: qadaSetupTent,
            children: [
              TentPage(
                top: AppSpacing.lg,
                child: Text(
                  context.l10n.qadaUnavailable,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          QadaStatus.ready =>
            state.snapshot?.hasPlan == true
                ? QadaPlanView(state: state, snapshot: state.snapshot!)
                : const QadaSetupView(),
        },
      ),
    );
  }
}
