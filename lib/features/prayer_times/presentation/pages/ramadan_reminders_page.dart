import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/prayer_times/domain/ramadan_reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/presentation/notification_explain.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/reminders_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The two reminders of Ramadan: a little before iftar, and before suhoor ends at the time the
/// user chooses. They come on the days of Ramadan only, whatever the prayer reminders are.
class RamadanRemindersPage extends StatelessWidget {
  const RamadanRemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cubit = context.read<RemindersCubit>();
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    Future<bool> explain() => explainNotifications(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ramadanRemindersTitle)),
      body: ContentWidth(
        child: BlocBuilder<PrayerCubit, PrayerState>(
          builder: (context, prayerState) {
            final reminders = prayerState.preferences.reminders;
            final s = reminders.ramadan;
            return BlocBuilder<RemindersCubit, RemindersState>(
              builder: (context, state) {
                void save(RamadanReminderSettings next) =>
                    cubit.setRamadan(next, explain: explain);
                final needsPlace = state.problem == ReminderProblem.needsPlace;
                final refused =
                    state.problem == ReminderProblem.denied ||
                    state.problem == ReminderProblem.needsSettings;
                return ListView(
                  padding: const EdgeInsets.all(
                    AppSpacing.lg,
                  ).withBottomInset(context),
                  children: [
                    if (needsPlace || refused) ...[
                      StatusBanner(
                        message: needsPlace
                            ? l10n.remindersNeedPlace
                            : l10n.remindersDenied,
                        kind: needsPlace ? StatusKind.info : StatusKind.warning,
                        actionLabel: refused ? l10n.openSettings : null,
                        onAction: refused ? cubit.openSettings : null,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    SettingsSection(
                      children: [
                        SettingsSwitchRow(
                          icon: Icons.nights_stay_outlined,
                          title: l10n.ramadanIftarSwitch,
                          subtitle: digits.localize(
                            l10n.ramadanIftarHint(
                              RamadanReminderSettings.iftarMinutes,
                            ),
                          ),
                          value: s.iftar,
                          onChanged: state.busy
                              ? null
                              : (on) => save(s.copyWith(iftar: on)),
                        ),
                      ],
                    ),
                    SettingsSection(
                      footer: [
                        l10n.ramadanRemindersFooter,
                        if (s.active && isAndroid && !reminders.exactTiming)
                          l10n.ramadanExactHint(l10n.remindersExact),
                      ].join('\n'),
                      children: [
                        SettingsSwitchRow(
                          icon: Icons.wb_twilight,
                          title: l10n.ramadanSuhoorSwitch,
                          subtitle: l10n.ramadanSuhoorHint,
                          value: s.suhoor,
                          onChanged: state.busy
                              ? null
                              : (on) => save(s.copyWith(suhoor: on)),
                        ),
                        if (s.suhoor)
                          SettingsChoiceChips<int>(
                            selected: s.suhoorMinutes,
                            onSelected: (m) =>
                                save(s.copyWith(suhoorMinutes: m)),
                            options: [
                              for (final m
                                  in RamadanReminderSettings.suhoorOptions)
                                (m, digits.localize(l10n.durationMinutes(m))),
                            ],
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
