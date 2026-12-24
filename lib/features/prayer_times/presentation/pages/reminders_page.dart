import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/notifications/notification_gateway.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/adhan_sounds/domain/adhan_sound.dart';
import 'package:mynewapp/features/adhan_sounds/presentation/pages/adhan_sounds_page.dart';
import 'package:mynewapp/features/prayer_times/domain/place_zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/presentation/notification_explain.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/quiet_hours_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/ramadan_reminders_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/salawat_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/reminders_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Choose which prayer times get a reminder, how long before, and how it sounds.
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RemindersCubit(
        prayer: context.read<PrayerCubit>(),
        services: context.read<PrayerServices>(),
      )..load(),
      child: const _RemindersScaffold(),
    );
  }
}

class _RemindersScaffold extends StatefulWidget {
  const _RemindersScaffold();

  @override
  State<_RemindersScaffold> createState() => _RemindersScaffoldState();
}

/// How the reminders sound in the choice shown on the page. The adhan is one of the system-sound
/// settings (a downloaded recording in place of the system sound).
enum _SoundChoice { system, adhan, silent }

class _RemindersScaffoldState extends State<_RemindersScaffold>
    with WidgetsBindingObserver {
  /// Whether downloaded adhan recordings can be used on this phone (Android 10 and later, with the
  /// feature on). Asked once.
  late final Future<bool> _adhanSupported =
      context.read<PrayerServices>().adhan?.isSupported() ??
      Future<bool>.value(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the system settings: look at the permission again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<RemindersCubit>().load();
    }
  }

  Future<bool> _explainExact() async {
    final l10n = context.l10n;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.remindersExactExplainTitle),
        content: Text(l10n.remindersExactExplainBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.continueAction),
          ),
        ],
      ),
    );
    return agreed ?? false;
  }

  Future<bool> _explain() => explainNotifications(context);

  void _openAdhan() {
    final services = context.read<PrayerServices>();
    final library = services.adhan;
    if (library != null) {
      _openSub(AdhanSoundsPage(library: library, player: services.adhanPlayer));
    }
  }

  /// Opens a reminders sub-page that shares this page's state.
  void _openSub(Widget page) {
    Navigator.of(context).push(
      appRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<PrayerCubit>()),
            BlocProvider.value(value: context.read<RemindersCubit>()),
          ],
          child: page,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final cubit = context.read<RemindersCubit>();
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersHeading)),
      body: ContentWidth(
        child: BlocBuilder<PrayerCubit, PrayerState>(
          builder: (context, prayerState) {
            final settings = prayerState.preferences.reminders;
            return BlocBuilder<RemindersCubit, RemindersState>(
              builder: (context, state) {
                final denied =
                    settings.enabled &&
                    state.permission != null &&
                    state.permission != PermissionState.granted;
                final busy = state.busy;
                return ListView(
                  padding: const EdgeInsets.all(
                    AppSpacing.lg,
                  ).withBottomInset(context),
                  children: [
                    // The one switch that matters most, as the page's headline.
                    _RemindersHero(
                      enabled: settings.enabled,
                      summary: _summary(
                        context,
                        settings,
                        state,
                        prayerState,
                        digits,
                      ),
                      onChanged: busy
                          ? null
                          : (on) => cubit.setEnabled(on, explain: _explain),
                    ),
                    ..._messages(context, state, denied, settings),
                    const SizedBox(height: AppSpacing.xl),
                    // What only applies to prayer reminders shows while they are on.
                    if (settings.enabled) ...[
                      SectionHeading(l10n.remindersWhich),
                      const SizedBox(height: AppSpacing.sm),
                      _PrayerGrid(
                        children: [
                          for (final prayer in Prayer.values)
                            _PrayerToggle(
                              key: ValueKey('reminder-${prayer.name}'),
                              prayer: prayer,
                              name: prayerName(l10n, prayer),
                              time: _timeOf(context, prayerState, prayer),
                              on: settings.prayers.contains(prayer),
                              onChanged: busy
                                  ? null
                                  : (on) => cubit.setPrayer(prayer, on: on),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SettingsSection(
                        title: l10n.remindersLead,
                        footer: settings.leadMinutes > 0
                            ? l10n.remindersNearHint
                            : null,
                        children: [
                          SettingsChoiceChips<int>(
                            selected: settings.leadMinutes,
                            onSelected: cubit.setLead,
                            options: [
                              for (final m in ReminderSettings.leadOptions)
                                (
                                  m,
                                  m == 0
                                      ? l10n.remindersLeadNone
                                      : digits.localize(
                                          l10n.remindersLeadMinutes(m),
                                        ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      SettingsSection(
                        title: l10n.wakeUpHeading,
                        footer:
                            settings.wakeUp &&
                                isAndroid &&
                                !settings.exactTiming
                            ? l10n.wakeUpExactHint(l10n.remindersExact)
                            : null,
                        children: [
                          SettingsSwitchRow(
                            icon: Icons.alarm,
                            title: l10n.wakeUpSwitch,
                            subtitle: l10n.wakeUpHint,
                            value: settings.wakeUp,
                            onChanged: busy
                                ? null
                                : (on) => cubit.setWakeUp(on: on),
                          ),
                          if (settings.wakeUp)
                            SettingsChoiceChips<int>(
                              selected: settings.wakeUpMinutes,
                              onSelected: cubit.setWakeUpMinutes,
                              options: [
                                for (final m in ReminderSettings.wakeUpOptions)
                                  (m, digits.localize(l10n.wakeUpBefore(m))),
                              ],
                            ),
                        ],
                      ),
                    ],
                    _soundSection(context, settings, state),
                    SettingsSection(
                      title: l10n.remindersMore,
                      children: [
                        if (context.read<PrayerServices>().ramadanReminders)
                          SettingsRow(
                            icon: Icons.nights_stay_outlined,
                            title: l10n.ramadanRemindersTitle,
                            value: settings.ramadan.active
                                ? l10n.statusOn
                                : l10n.statusOff,
                            onTap: () => _openSub(const RamadanRemindersPage()),
                          ),
                        SettingsRow(
                          icon: Icons.notifications_none_rounded,
                          title: l10n.salawatTitle,
                          value: settings.salawat.enabled
                              ? l10n.statusOn
                              : l10n.statusOff,
                          onTap: () => _openSub(const SalawatPage()),
                        ),
                        SettingsRow(
                          icon: Icons.bedtime_outlined,
                          title: l10n.quietTitle,
                          value: settings.quietEnabled
                              ? l10n.statusOn
                              : l10n.statusOff,
                          onTap: () => _openSub(const QuietHoursPage()),
                        ),
                      ],
                    ),
                    if (isAndroid)
                      SettingsSection(
                        footer: settings.exactTiming
                            ? null
                            : l10n.remindersTiming,
                        children: [
                          SettingsSwitchRow(
                            icon: Icons.timer_outlined,
                            title: l10n.remindersExact,
                            subtitle: l10n.remindersExactHint,
                            value: settings.exactTiming,
                            onChanged: busy
                                ? null
                                : (on) => cubit.setExact(
                                    on,
                                    explain: _explainExact,
                                  ),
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

  /// How reminders sound and feel, and a way to hear one now.
  Widget _soundSection(
    BuildContext context,
    ReminderSettings settings,
    RemindersState state,
  ) {
    final l10n = context.l10n;
    final cubit = context.read<RemindersCubit>();
    return FutureBuilder<bool>(
      future: _adhanSupported,
      builder: (context, adhan) {
        final withAdhan = adhan.data ?? false;
        final choice = settings.sound == NotificationSound.silent
            ? _SoundChoice.silent
            : settings.adhanId != null
            ? _SoundChoice.adhan
            : _SoundChoice.system;
        return SettingsSection(
          title: l10n.remindersSound,
          children: [
            SettingsChoiceChips<_SoundChoice>(
              selected: choice,
              onSelected: (picked) {
                switch (picked) {
                  case _SoundChoice.system:
                    cubit.setSound(NotificationSound.system);
                  case _SoundChoice.silent:
                    cubit.setSound(NotificationSound.silent);
                  case _SoundChoice.adhan:
                    // Nothing chosen yet: go and choose one.
                    _openAdhan();
                }
              },
              options: [
                (_SoundChoice.system, l10n.remindersSoundSystem),
                if (withAdhan) (_SoundChoice.adhan, l10n.remindersSoundAdhan),
                (_SoundChoice.silent, l10n.remindersSoundSilent),
              ],
            ),
            if (withAdhan && choice == _SoundChoice.adhan) ...[
              SettingsRow(
                icon: Icons.graphic_eq,
                title: l10n.adhanChooseTile,
                value:
                    adhanById(
                      settings.adhanId,
                    )?.name(l10n.localeName.startsWith('ar')) ??
                    l10n.adhanNoneChosen,
                onTap: _openAdhan,
              ),
              // iOS only: its notification can only carry a short clip of the adhan (capped at 30
              // seconds by the system), so this plays the full recording in the app instead, when
              // it can (see docs/ADHAN_SOUNDS.md). Android already plays the full recording as the
              // notification's own sound.
              if (Platform.isIOS)
                SettingsSwitchRow(
                  icon: Icons.music_note_outlined,
                  title: l10n.remindersFullAdhan,
                  subtitle: l10n.remindersFullAdhanHint,
                  value: settings.fullAdhan,
                  onChanged: (on) => cubit.setFullAdhan(on: on),
                ),
            ],
            // This phone cannot use a downloaded recording as the reminder's sound (so "Adhan" is
            // not one of the choices above), but it can still download one and play it in the app.
            if (!withAdhan && context.read<PrayerServices>().adhan != null)
              SettingsRow(
                icon: Icons.graphic_eq,
                title: l10n.adhanBrowseTile,
                onTap: _openAdhan,
              ),
            SettingsSwitchRow(
              icon: Icons.vibration,
              title: l10n.remindersVibrate,
              value: settings.vibrate,
              onChanged: (on) => cubit.setVibrate(on: on),
            ),
            SettingsRow(
              icon: Icons.notifications_active_outlined,
              title: l10n.remindersTest,
              showChevron: false,
              onTap: state.busy
                  ? null
                  : () => cubit.sendTest(explain: _explain),
            ),
          ],
        );
      },
    );
  }

  /// Today's time of [prayer] at the chosen place, or null when there are no times.
  String? _timeOf(BuildContext context, PrayerState state, Prayer prayer) {
    final time = state.today?.times[prayer];
    final zone = state.zone;
    if (time == null || zone == null) return null;
    return formatClock(
      zone.wallClockAt(time),
      arabic: context.apiLanguage == 'ar',
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      digits: context.digits,
    );
  }

  /// "Reminders are off", or how many are scheduled and which comes next.
  String _summary(
    BuildContext context,
    ReminderSettings settings,
    RemindersState state,
    PrayerState prayerState,
    Digits digits,
  ) {
    final l10n = context.l10n;
    if (!settings.enabled) return l10n.remindersOff;
    // Prayer reminders only: salawat reminders have their own page.
    final count = digits.localize(
      l10n.remindersCount(state.status.scheduledPrayers),
    );
    final next = state.status.nextPrayer;
    final place = prayerState.preferences.location;
    if (next == null || place == null) return count;
    final zone = zoneForPlace(place);
    final time = formatClock(
      zone.wallClockAt(
        next.fireAt.add(Duration(minutes: settings.leadMinutes)),
      ),
      arabic: context.apiLanguage == 'ar',
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      digits: digits,
    );
    final prayerLabel = prayerName(l10n, Prayer.values.byName(next.key));
    return '$count\n${l10n.remindersNext(prayerLabel, time)}';
  }

  List<Widget> _messages(
    BuildContext context,
    RemindersState state,
    bool denied,
    ReminderSettings settings,
  ) {
    final l10n = context.l10n;
    final cubit = context.read<RemindersCubit>();
    String? text;
    var kind = StatusKind.warning;
    var offerSettings = false;
    if (state.problem == ReminderProblem.needsPlace) {
      text = l10n.remindersNeedPlace;
      kind = StatusKind.info;
    } else if (state.problem == ReminderProblem.denied ||
        state.problem == ReminderProblem.needsSettings ||
        denied) {
      text = l10n.remindersDenied;
      offerSettings = true;
    } else if (state.problem == ReminderProblem.exactNotAllowed ||
        (settings.exactTiming && state.status.exactDenied)) {
      text = l10n.remindersExactMissing;
      offerSettings = true;
    } else if (state.problem == ReminderProblem.unavailable) {
      text = l10n.locationUnavailable;
      kind = StatusKind.error;
    } else if (state.status.failed > 0) {
      text = l10n.remindersFailed;
    }
    if (text == null) return const [];
    return [
      const SizedBox(height: AppSpacing.md),
      StatusBanner(
        message: text,
        kind: kind,
        actionLabel: offerSettings ? l10n.openSettings : null,
        onAction: offerSettings ? cubit.openSettings : null,
      ),
    ];
  }
}

/// The main switch on the midnight-emerald panel the home and prayer pages use for their
/// headline, with how many reminders are set and which comes next.
class _RemindersHero extends StatelessWidget {
  const _RemindersHero({
    required this.enabled,
    required this.summary,
    required this.onChanged,
  });

  final bool enabled;
  final String summary;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Material(
        color: colors.hero,
        child: Stack(
          children: [
            Positioned.fill(
              child: GeometricPattern(
                color: colors.heroAccent.withValues(alpha: 0.08),
                tileSize: 44,
              ),
            ),
            Theme(
              data: theme.copyWith(
                switchTheme: SwitchThemeData(
                  thumbColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? colors.hero
                        : colors.onHeroMuted,
                  ),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? colors.heroAccent
                        : colors.onHero.withValues(alpha: 0.14),
                  ),
                  trackOutlineColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? colors.heroAccent
                        : colors.onHeroMuted,
                  ),
                ),
              ),
              // One node for a screen reader: the title, the summary and the state.
              child: MergeSemantics(
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  leading: ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.heroAccent.withValues(alpha: 0.16),
                        border: Border.all(
                          color: colors.heroAccent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: AppIcon(
                        enabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        color: colors.heroAccent,
                      ),
                    ),
                  ),
                  title: Text(
                    context.l10n.remindersSwitch,
                    style: TextStyle(
                      fontSize: AppTextSize.heading,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: colors.onHero,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      summary,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        height: AppLineHeight.body,
                        color: colors.onHeroMuted,
                      ),
                    ),
                  ),
                  trailing: AppSwitch(
                    value: enabled,
                    onChanged: onChanged,
                    activeColor: colors.heroAccent,
                    inactiveColor: colors.onHero.withValues(alpha: 0.2),
                    thumbColor: colors.onHero,
                  ),
                  onTap: onChanged == null ? null : () => onChanged!(!enabled),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The six prayer tiles, three to a row (two with large text or on a narrow screen), each row
/// as tall as its tallest tile.
class _PrayerGrid extends StatelessWidget {
  const _PrayerGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = large || constraints.maxWidth < 330 ? 2 : 3;
        return Column(
          children: [
            for (var start = 0; start < children.length; start += columns) ...[
              if (start > 0) const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + columns; i++) ...[
                      if (i > start) const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: i < children.length
                            ? children[i]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// One prayer: its picture, name and today's time, filled and ticked while its reminder is on.
/// Tapping anywhere on it turns the reminder on or off.
class _PrayerToggle extends StatelessWidget {
  const _PrayerToggle({
    super.key,
    required this.prayer,
    required this.name,
    required this.time,
    required this.on,
    required this.onChanged,
  });

  final Prayer prayer;
  final String name;
  final String? time;
  final bool on;
  final ValueChanged<bool>? onChanged;

  static IconData _icon(Prayer prayer) => switch (prayer) {
    Prayer.fajr => Icons.wb_twilight,
    Prayer.sunrise => Icons.wb_sunny_outlined,
    Prayer.dhuhr => Icons.light_mode_outlined,
    Prayer.asr => Icons.sunny_snowing,
    Prayer.maghrib => Icons.nights_stay_outlined,
    Prayer.isha => Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadius.control + 2);
    final tap = onChanged == null ? null : () => onChanged!(!on);
    final foreground = on ? scheme.onPrimaryContainer : scheme.onSurface;
    return Semantics(
      container: true,
      toggled: on,
      enabled: onChanged != null,
      label: time == null ? name : '$name, $time',
      excludeSemantics: true,
      onTap: tap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.short),
        decoration: BoxDecoration(
          color: on ? scheme.primaryContainer : scheme.surfaceContainerLowest,
          borderRadius: radius,
          border: Border.all(
            color: on
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outlineVariant,
            width: on ? AppBorders.emphasis : AppBorders.hairline,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIcon(
                        _icon(prayer),
                        size: AppSizes.iconSmall + 2,
                        color: on ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      const Spacer(),
                      AppIcon(
                        on
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        size: AppSizes.iconSmall,
                        color: on ? scheme.primary : scheme.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: AppTextSize.body + 1,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                  if (time != null)
                    Text(
                      time!,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        color: on
                            ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
