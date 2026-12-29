import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/core/widgets/animated_state_switcher.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';
import 'package:mynewapp/features/home/presentation/widgets/home_sky.dart';
import 'package:mynewapp/features/onboarding/presentation/state/first_run_cubit.dart';
import 'package:mynewapp/features/prayer_times/domain/city.dart';
import 'package:mynewapp/features/prayer_times/domain/location_setup.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/city_picker_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The first thing a new user sees: where they pray (location, explained before the system asks),
/// then the reminders with the adhan and salawat already on (notifications, explained the same
/// way). [onDone] opens the app, whatever the user allowed.
class FirstRunPage extends StatefulWidget {
  const FirstRunPage({super.key, required this.services, required this.onDone});

  final PrayerServices services;
  final VoidCallback onDone;

  @override
  State<FirstRunPage> createState() => _FirstRunPageState();
}

class _FirstRunPageState extends State<FirstRunPage> {
  late final PrayerCubit _prayer = PrayerCubit(widget.services)..load();
  late final FirstRunCubit _run = FirstRunCubit(
    prayer: _prayer,
    services: widget.services,
  )..load();

  @override
  void dispose() {
    _run.close();
    _prayer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallClock = const DeviceTimeZone().wallClockAt(
      widget.services.clock.now(),
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _prayer),
        BlocProvider.value(value: _run),
      ],
      child: BlocListener<FirstRunCubit, FirstRunState>(
        listenWhen: (previous, current) =>
            previous.step != current.step && current.step == FirstRunStep.done,
        listener: (context, state) => widget.onDone(),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.zero.withBottomInset(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Welcome(sky: SkyMoment.byClock(wallClock)),
                ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: BlocBuilder<FirstRunCubit, FirstRunState>(
                      buildWhen: (previous, current) =>
                          previous.step != current.step,
                      builder: (context, state) => AnimatedStateSwitcher(
                        child: state.step == FirstRunStep.place
                            ? _PlaceStep(
                                key: const ValueKey('place'),
                                services: widget.services,
                              )
                            : const _RemindersStep(key: ValueKey('reminders')),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The greeting over the sky as it is now on the phone's clock.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.sky});

  final SkyMoment sky;

  /// Room under the words for the city and the mosque.
  static const double _skyline = 92;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = MediaQuery.paddingOf(context).top;
    // The same light ink and shadow as the home screen's words over the sky, readable at every
    // hour (see the sky's contrast test).
    const ink = Color(0xFFFFFBF2);
    final shadow = [
      Shadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 12),
    ];
    return Stack(
      children: [
        Positioned.fill(
          child: HomeSky(
            moment: sky,
            ground: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: top + 260),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              top + AppSpacing.xxl,
              AppSpacing.xl,
              _skyline,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.onboardingWelcome(l10n.appName),
                    style: TextStyle(
                      fontFamily: AppFonts.reading,
                      fontSize: 40,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      shadows: shadow,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.onboardingWelcomeLine,
                  style: TextStyle(
                    fontFamily: AppFonts.ui,
                    fontSize: AppTextSize.body,
                    height: AppLineHeight.body,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    shadows: shadow,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Step 1 of 2", the step's title and why it is asked.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.step,
    required this.title,
    required this.body,
  });

  final int step;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.onboardingStep(digits.format(step), digits.format(2)),
          style: AppTypography.of(
            context,
          ).meta.copyWith(color: scheme.primary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(title, style: AppTypography.of(context).editorial),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          style: TextStyle(
            fontSize: AppTextSize.body,
            height: AppLineHeight.body,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Step 1: the place, from the phone's location or a city chosen by hand. The words above the
/// buttons are the explanation, so the system's prompt follows the tap directly.
class _PlaceStep extends StatelessWidget {
  const _PlaceStep({super.key, required this.services});

  final PrayerServices services;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<PrayerCubit>();
    return BlocBuilder<PrayerCubit, PrayerState>(
      builder: (context, state) {
        final problem = state.setupProblem == null
            ? null
            : locationProblemMessage(l10n, state.setupProblem!);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepHeader(
              step: 1,
              title: l10n.onboardingPlaceTitle,
              body: l10n.onboardingPlaceBody,
            ),
            if (problem != null) ...[
              const SizedBox(height: AppSpacing.lg),
              StatusBanner(
                message: problem,
                kind: StatusKind.warning,
                actionLabel: switch (state.setupProblem) {
                  LocationSetupStatus.needsSettings ||
                  LocationSetupStatus.serviceDisabled => l10n.openSettings,
                  _ => null,
                },
                onAction: switch (state.setupProblem) {
                  LocationSetupStatus.needsSettings => cubit.openAppSettings,
                  LocationSetupStatus.serviceDisabled =>
                    cubit.openLocationSettings,
                  _ => null,
                },
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (state.locating)
              Semantics(
                liveRegion: true,
                label: l10n.locating,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(l10n.locating)),
                  ],
                ),
              )
            else
              FilledButton.icon(
                onPressed: () => cubit.useMyLocation(explain: () async => true),
                icon: const AppIcon(Icons.my_location),
                label: Text(l10n.useMyLocation),
              ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: state.locating ? null : () => _pickCity(context),
              icon: const AppIcon(Icons.location_city),
              label: Text(l10n.chooseCity),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickCity(BuildContext context) async {
    final cubit = context.read<PrayerCubit>();
    final language = context.apiLanguage;
    final city = await Navigator.of(context).push<City>(
      appRoute<City>(
        builder: (_) => CityPickerPage(loadCities: services.loadCities),
      ),
    );
    if (city != null) await cubit.selectCity(city, languageCode: language);
  }
}

/// Step 2: today's times at the chosen place, and the reminders with everything on. One tap asks
/// for the notification permission and saves; "Not now" leaves them off.
class _RemindersStep extends StatelessWidget {
  const _RemindersStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = context.watch<PrayerCubit>().state;
    final cubit = context.read<FirstRunCubit>();
    final android = Theme.of(context).platform == TargetPlatform.android;
    final arabic = context.apiLanguage == 'ar';
    return BlocBuilder<FirstRunCubit, FirstRunState>(
      builder: (context, state) {
        final busy = state.busy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StepHeader(
              step: 2,
              title: l10n.onboardingRemindersTitle,
              body: switch (prayer.preferences.location?.name) {
                final String place when place.isNotEmpty =>
                  l10n.onboardingRemindersBody(place),
                _ => l10n.onboardingRemindersBodyHere,
              },
            ),
            if (prayer.today != null && prayer.zone != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _TodayTimes(prayer: prayer),
            ],
            const SizedBox(height: AppSpacing.xl),
            SettingsSection(
              children: [
                if (state.adhanOffered)
                  SettingsSwitchRow(
                    icon: Icons.campaign_outlined,
                    title: l10n.onboardingAdhan,
                    subtitle: l10n.onboardingAdhanHint(
                      firstRunAdhan.name(arabic),
                    ),
                    value: state.adhan,
                    onChanged: busy ? null : (on) => cubit.setAdhan(on: on),
                  ),
                SettingsSwitchRow(
                  icon: Icons.favorite_outline_rounded,
                  tint: SettingsTint.gold,
                  title: l10n.onboardingSalawat,
                  subtitle: l10n.onboardingSalawatHint,
                  value: state.salawat,
                  onChanged: busy ? null : (on) => cubit.setSalawat(on: on),
                ),
                if (android)
                  SettingsSwitchRow(
                    icon: Icons.timer_outlined,
                    tint: SettingsTint.slate,
                    title: l10n.remindersExact,
                    subtitle: l10n.onboardingExactHint,
                    value: state.exact,
                    onChanged: busy ? null : (on) => cubit.setExact(on: on),
                  ),
              ],
            ),
            if (state.problem != null) ...[
              StatusBanner(
                message: l10n.onboardingRefused(
                  l10n.navPrayer,
                  l10n.remindersHeading,
                ),
                kind: StatusKind.warning,
                actionLabel: state.problem == FirstRunProblem.needsSettings
                    ? l10n.openSettings
                    : null,
                onAction: state.problem == FirstRunProblem.needsSettings
                    ? cubit.openSettings
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            FilledButton.icon(
              onPressed: busy ? null : () => cubit.turnOn(android: android),
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const AppIcon(Icons.notifications_active_outlined),
              label: Text(l10n.onboardingTurnOn),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: busy ? null : cubit.skip,
              child: Text(l10n.notNow),
            ),
          ],
        );
      },
    );
  }
}

/// The five prayers of today at the chosen place: side by side when they fit, else one per row.
class _TodayTimes extends StatelessWidget {
  const _TodayTimes({required this.prayer});

  final PrayerState prayer;

  static const _five = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final type = AppTypography.of(context);
    final day = prayer.today!;
    final zone = prayer.zone!;
    final next = prayer.moment?.next;
    String time(Prayer p) => formatClock(
      zone.wallClockAt(day[p]),
      arabic: context.apiLanguage == 'ar',
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      digits: context.digits,
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.onboardingTodayTimes,
            style: type.meta.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final inRow = constraints.maxWidth / 5 >= 64 * scale;
              final cells = [
                for (final p in _five)
                  MergeSemantics(
                    child: _Time(
                      name: prayerName(l10n, p),
                      time: time(p),
                      highlighted: p == next,
                      inRow: inRow,
                      color: p == next ? scheme.primary : null,
                    ),
                  ),
              ];
              return inRow
                  ? Row(children: [for (final c in cells) Expanded(child: c)])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final c in cells)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: c,
                          ),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time({
    required this.name,
    required this.time,
    required this.highlighted,
    required this.inRow,
    this.color,
  });

  final String name;
  final String time;
  final bool highlighted;
  final bool inRow;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final weight = highlighted ? FontWeight.w800 : FontWeight.w600;
    final nameText = Text(
      name,
      textAlign: inRow ? TextAlign.center : null,
      style: TextStyle(
        fontSize: AppTextSize.meta,
        fontWeight: weight,
        color: color ?? scheme.onSurfaceVariant,
      ),
    );
    final timeText = Text(
      time,
      textAlign: inRow ? TextAlign.center : null,
      style: TextStyle(
        fontSize: AppTextSize.body,
        fontWeight: weight,
        color: color ?? scheme.onSurface,
      ),
    );
    return inRow
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              nameText,
              const SizedBox(height: AppSpacing.xs),
              FittedBox(fit: BoxFit.scaleDown, child: timeText),
            ],
          )
        : Row(
            children: [
              Expanded(child: nameText),
              timeText,
            ],
          );
  }
}
