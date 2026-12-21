import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/core/widgets/switch_row.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/notification_explain.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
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
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: Text(context.l10n.qadaTitle)),
          body: switch (state.status) {
            QadaStatus.loading => const LoadingView(),
            QadaStatus.unavailable => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  context.l10n.qadaUnavailable,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            QadaStatus.ready =>
              state.snapshot?.hasPlan == true
                  ? _Plan(state: state, snapshot: state.snapshot!)
                  : const _Setup(),
          },
        ),
      ),
    );
  }
}

/// Zero is written with a Western digit: the Arabic-Indic zero looks like a dot in Cairo.
String _number(Digits digits, int n) => n == 0 ? '0' : digits.format(n);

/// [digits] applied to every number in [text] except a lone zero (see [_number]).
String _localized(Digits digits, String text) => text.replaceAllMapped(
  RegExp(r'\d+'),
  (m) => m[0] == '0' ? '0' : digits.localize(m[0]!),
);

/// First screen: how many days are owed.
class _Setup extends StatefulWidget {
  const _Setup();

  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  static const _presets = [3, 5, 7];
  static const _defaultTotal = 7;

  int _total = _defaultTotal;

  Future<void> _askOther() async {
    final entered = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(initial: _total),
    );
    if (entered != null && mounted) setState(() => _total = entered);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<QadaCubit>();
    final isOther = !_presets.contains(_total);
    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
        children: [
          const SizedBox(height: AppSpacing.lg),
          ExcludeSemantics(
            child: Icon(
              Icons.edit_calendar_outlined,
              size: 72,
              color: AppColors.of(context).gold,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.qadaEmptyTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.qadaEmptyBody,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.qadaHowMany,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final n in _presets)
                      ChoiceChip(
                        label: Text(_number(digits, n)),
                        selected: _total == n,
                        onSelected: (_) => setState(() => _total = n),
                      ),
                    ChoiceChip(
                      avatar: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(
                        isOther ? _number(digits, _total) : l10n.qadaOther,
                      ),
                      selected: isOther,
                      onSelected: (_) => _askOther(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.qadaNotSure,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: () => cubit.setTotal(_total),
            child: Text(_localized(digits, l10n.qadaSaveDays(_total))),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await cubit.setTotal(0);
              if (!cubit.state.saveFailed) navigator.maybePop();
            },
            child: Text(l10n.qadaNothingOwed),
          ),
        ],
      ),
    );
  }
}

/// Asks for a number of days (1 to 999).
class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.initial});

  final int initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initial}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_controller.text);
    if (n != null && n >= 1 && n <= QadaSnapshot.maxTotal) {
      Navigator.of(context).pop(n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(context.l10n.qadaOtherTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(material.cancelButtonLabel),
        ),
        TextButton(onPressed: _submit, child: Text(material.okButtonLabel)),
      ],
    );
  }
}

/// The counter once a number has been entered.
class _Plan extends StatelessWidget {
  const _Plan({required this.state, required this.snapshot});

  final QadaState state;
  final QadaSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<QadaCubit>();
    final days = state.daysToRamadan;
    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
        children: [
          _Hero(snapshot: snapshot),
          const SizedBox(height: AppSpacing.lg),
          if (snapshot.finished)
            StatusBanner(message: l10n.qadaFinished, kind: StatusKind.success)
          else if (state.doneToday)
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.check),
              label: Text(l10n.qadaMarkedToday),
            )
          else
            FilledButton.icon(
              onPressed: cubit.markToday,
              icon: const Icon(Icons.check),
              label: Text(l10n.qadaMarkToday),
            ),
          if (snapshot.recent.isNotEmpty)
            Align(
              child: TextButton.icon(
                onPressed: cubit.undo,
                icon: const Icon(Icons.undo, size: 18),
                label: Text(l10n.qadaUndo),
              ),
            ),
          if (days != null && snapshot.owed > 0) ...[
            const SizedBox(height: AppSpacing.md),
            StatusBanner(
              message: _localized(context.digits, l10n.qadaAdvice(days)),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          _TotalCard(total: snapshot.total, floor: snapshot.done),
          if (cubit.reminders != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _ReminderRow(state: state),
          ],
          if (snapshot.recent.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _RecentCard(days: snapshot.recent),
          ],
        ],
      ),
    );
  }
}

/// The emerald card: days still owed, the ring and one dot per day (up to ten).
class _Hero extends StatelessWidget {
  const _Hero({required this.snapshot});

  final QadaSnapshot snapshot;

  static const _maxDots = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    final progress = snapshot.total == 0 ? 0.0 : snapshot.done / snapshot.total;
    final owedText = _localized(digits, l10n.qadaDaysCount(snapshot.owed));
    final progressText = _localized(
      digits,
      l10n.qadaProgress(snapshot.done, snapshot.total),
    );
    return Semantics(
      container: true,
      label: '${l10n.qadaOwedLabel} $owedText. $progressText',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: colors.hero,
            borderRadius: BorderRadius.circular(AppRadius.sheet),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox.square(
                    dimension: 96,
                    child: CustomPaint(
                      painter: _RingPainter(
                        progress: progress,
                        track: colors.onHero.withValues(alpha: 0.18),
                        arc: colors.heroAccent,
                      ),
                      child: Center(
                        child: Text(
                          _number(digits, snapshot.owed),
                          style: TextStyle(
                            color: colors.onHero,
                            fontSize: AppTextSize.title,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.qadaOwedLabel,
                          style: TextStyle(color: colors.onHeroMuted),
                        ),
                        Text(
                          snapshot.finished ? l10n.qadaFinished : owedText,
                          style: TextStyle(
                            color: colors.onHero,
                            fontSize: AppTextSize.heading,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          progressText,
                          style: TextStyle(color: colors.onHeroMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (snapshot.total <= _maxDots) ...[
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < snapshot.total; i++)
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < snapshot.done
                              ? colors.heroAccent
                              : Colors.transparent,
                          border: Border.all(
                            color: i < snapshot.done
                                ? colors.heroAccent
                                : colors.onHeroMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.arc,
  });

  final double progress;
  final Color track;
  final Color arc;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset.zero & size;
    final area = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(area, 0, math.pi * 2, false, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        area,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0, 1),
        false,
        paint..color = arc,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.arc != arc;
}

/// "Days you owed" with plus and minus, to correct the number entered at the start.
class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total, required this.floor});

  final int total;

  /// The total cannot go below what is already logged.
  final int floor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<QadaCubit>();
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.qadaTotalTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.qadaTotalHint,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          IconButton.filledTonal(
            tooltip: l10n.qadaDecrease,
            onPressed: total > floor && total > 1
                ? () => cubit.setTotal(total - 1)
                : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 44,
            child: Text(
              _number(digits, total),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton.filledTonal(
            tooltip: l10n.qadaIncrease,
            onPressed: total < QadaSnapshot.maxTotal
                ? () => cubit.setTotal(total + 1)
                : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

/// The last few days a make-up fast was logged.
class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.days});

  final List<DayKey> days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.qadaRecentTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final day in days)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  const Icon(Icons.nightlight_outlined, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(weekdayName(l10n, day.weekday))),
                  Text(_short(l10n, digits, day)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _short(AppLocalizations l10n, Digits digits, DayKey day) =>
      '${digits.format(day.day)} ${gregorianMonthName(l10n, day.month)}';
}

/// The optional weekly reminder: one switch, off until the user turns it on.
class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.state});

  final QadaState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<QadaCubit>();
    final problem = state.reminderProblem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchRow(
          title: l10n.qadaReminderSwitch,
          subtitle: _localized(context.digits, l10n.qadaReminderHint),
          value: state.reminderOn,
          onChanged: (on) => cubit.setReminder(
            on,
            explain: () => explainNotifications(context),
          ),
        ),
        if (problem == QadaReminderOutcome.needsSettings ||
            problem == QadaReminderOutcome.denied) ...[
          const SizedBox(height: AppSpacing.md),
          StatusBanner(
            message: l10n.remindersDenied,
            kind: StatusKind.warning,
            actionLabel: l10n.openSettings,
            onAction: cubit.openNotificationSettings,
          ),
        ] else if (problem == QadaReminderOutcome.unavailable) ...[
          const SizedBox(height: AppSpacing.md),
          StatusBanner(
            message: l10n.qadaReminderProblem,
            kind: StatusKind.warning,
          ),
        ],
      ],
    );
  }
}
