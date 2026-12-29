import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/clock_format.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/core/widgets/tool_glyph.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/pages/adhkar_page.dart';
import 'package:mynewapp/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';
import 'package:mynewapp/features/adhkar/presentation/widgets/adhkar_style.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_service.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_entry.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';
import 'package:mynewapp/features/home/presentation/widgets/hadith_calendar_page.dart';
import 'package:mynewapp/features/home/presentation/widgets/home_sky.dart';
import 'package:mynewapp/features/home/presentation/widgets/ramadan_lights.dart';
import 'package:mynewapp/features/home/presentation/widgets/ramadan_start_card.dart';
import 'package:mynewapp/features/home/presentation/widgets/rolling_clock.dart';
import 'package:mynewapp/features/home/presentation/widgets/soft_switch.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_date.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_moment.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/countdown_text.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/qibla_page.dart';
import 'package:mynewapp/features/prayer_times/presentation/prayer_labels.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/widgets/follow_place.dart';
import 'package:mynewapp/features/prayer_times/presentation/widgets/prayer_countdown.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/presentation/widgets/riwaya_in_use.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_moment.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_start_question.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/features/tracker/presentation/pages/tracker_page.dart';
import 'package:mynewapp/features/tracker/presentation/state/tracker_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The first section: today at a glance, and one tap to whatever the user came for.
///
/// - The sky as it is now at the user's place (the sun where it stands between the prayer times,
///   the moon of the Hijri date at night), with the next prayer, its time and how long is left.
///   In Ramadan the time left to iftar, and at night to the end of suhoor, takes its place.
/// - Today's five prayers with a mark for each one prayed (shared with the tracker).
/// - The adhkar for this time of day, and how far they have gone.
/// - The hadith of the day as a page of a wall calendar.
/// - Where the Quran reading stopped, and the tools: subha, Qibla, adhkar, tracker.
///
/// Every part that has no data (no place chosen, no storage, nothing read yet) simply is not
/// shown, apart from the place: without it the sky asks for a city.
class TodayPage extends StatefulWidget {
  const TodayPage({
    super.key,
    this.prayer,
    this.prayerLog,
    this.adhkar,
    this.tasbeeh,
    this.quranUserData,
    this.riwayat,
    this.onContinueQuran,
    this.onChoosePlace,
    this.ramadanEntry,
    this.ramadanMode = false,
    this.greetingPage,
    this.khatmaEntry,
    this.haptics = const SystemHaptics(),
  });

  final PrayerServices? prayer;
  final PrayerLogRepository? prayerLog;

  /// The Ramadan preparation entry (card and row); null when it is not offered.
  final Widget? ramadanEntry;

  /// Whether the sky counts to iftar and to the end of suhoor on the days of Ramadan.
  final bool ramadanMode;

  /// The greeting cards, offered in the days around Ramadan and Eid; null when they are not.
  final WidgetBuilder? greetingPage;

  /// The khatma's card; null when it is not offered.
  final Widget? khatmaEntry;

  /// The adhkar progress the whole app shares, so a dhikr said here counts in the adhkar page.
  final AdhkarCubit? adhkar;
  final TasbeehRepository? tasbeeh;
  final QuranUserData? quranUserData;

  /// The readings other than Hafs; null when they are not offered.
  final RiwayaSource? riwayat;

  /// Opens the Quran reader at [VerseRef] (in the Quran section).
  final ValueChanged<VerseRef>? onContinueQuran;

  /// Takes the user to where a place is chosen (the prayer section).
  final VoidCallback? onChoosePlace;
  final Haptics haptics;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  late final PrayerCubit? _prayer = widget.prayer == null
      ? null
      : (PrayerCubit(widget.prayer!)..load());
  late final TrackerCubit? _tracker =
      widget.prayer == null || widget.prayerLog == null
      ? null
      : (TrackerCubit(log: widget.prayerLog!, services: widget.prayer!)
          ..load());

  VerseRef? _lastRead;
  Timer? _minute;
  bool _active = false;

  DateTime _now() => widget.prayer?.clock.now() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readLastPlace();
    _scheduleMinute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Shown again (its section selected, or a page above it closed): something may have changed
    // elsewhere — a place chosen, a prayer marked, a verse read.
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_active) _reload();
    _active = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
      _scheduleMinute();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minute?.cancel();
    _prayer?.close();
    _tracker?.close();
    super.dispose();
  }

  bool _loadedOnce = false;

  void _reload() {
    // The first activation comes straight after creation, which already loads everything.
    if (!_loadedOnce) {
      _loadedOnce = true;
      return;
    }
    _prayer?.load();
    _tracker?.load();
    _readLastPlace();
  }

  Future<void> _readLastPlace() async {
    final data = widget.quranUserData;
    if (data == null) return;
    try {
      final place = await data.lastRead();
      if (mounted && place != _lastRead) setState(() => _lastRead = place);
    } on Object {
      // Nothing to continue from.
    }
  }

  /// Redraws on each new minute (the countdown and the sun move by the minute), and moves on to
  /// the next prayer once its time comes.
  void _scheduleMinute() {
    _minute?.cancel();
    final now = DateTime.now();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _minute = Timer(next.difference(now), () {
      if (!mounted) return;
      final moment = _prayer?.state.moment;
      if (moment != null && !_now().toUtc().isBefore(moment.nextAt)) {
        _prayer?.refresh();
        _tracker?.load();
      }
      setState(() {});
      _scheduleMinute();
    });
  }

  /// The Ramadan around the last date asked for: finding it walks through the calendar, and the
  /// page is drawn again every minute.
  (DateTime, HijriSettings, RamadanSeason?)? _season;

  RamadanSeason? _seasonAt(PrayerDay today, HijriSettings hijri) {
    if (!widget.ramadanMode) return null;
    var season = _season;
    if (season == null || season.$1 != today.date || season.$2 != hijri) {
      season = _season = (
        today.date,
        hijri,
        RamadanCalendar(
          converter: widget.prayer!.hijri,
          settings: hijri,
        ).seasonFor(today.date),
      );
    }
    return season.$3;
  }

  /// Ramadan starts on the day the user says. The countdown, the reminders and the widgets move
  /// with it.
  void _ramadanStarts(RamadanStartQuestion question, DateTime first) {
    widget.haptics.alignment();
    _prayer?.setHijri(question.answer(first));
    final l10n = context.l10n;
    final digits = context.digits;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.ramadanStartSaved(
              '${weekdayName(l10n, first.weekday)} ${digits.format(first.day)} '
              '${gregorianMonthName(l10n, first.month)}',
            ),
          ),
        ),
      );
  }

  /// A part of the fasting day has ended: on to the next one, and to the next prayer with it.
  void _ramadanPartEnded() {
    _prayer?.refresh();
    setState(() {});
  }

  void _open(Widget page) =>
      Navigator.of(context).push(appRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final prayer = _prayer;
    final content = prayer == null
        ? _content(context, const _Sky.unknown())
        : BlocBuilder<PrayerCubit, PrayerState>(
            bloc: prayer,
            builder: (context, state) => _content(context, _skyOf(state)),
          );
    return Scaffold(body: content);
  }

  _Sky _skyOf(PrayerState state) {
    final today = state.today;
    final zone = state.zone;
    if (state.status == PrayerStatus.loading) return const _Sky.unknown();
    if (state.status == PrayerStatus.needsSetup || today == null) {
      return _Sky(needsPlace: state.status == PrayerStatus.needsSetup);
    }
    final now = _now();
    PrayerMoment? moment;
    try {
      moment = PrayerMoment.at(today, now);
    } on ArgumentError {
      moment = state.moment;
    }
    SkyMoment sky;
    try {
      sky = SkyMoment.at(today, now);
    } on Object {
      sky = SkyMoment.byClock(
        (zone ?? const DeviceTimeZone()).wallClockAt(now),
      );
    }
    final hijri = state.preferences.hijri;
    final season = _seasonAt(today, hijri);
    return _Sky(
      place: state.preferences.location?.name,
      asksToFollow: state.preferences.asksToFollowPlace,
      day: today,
      zone: zone,
      moment: moment,
      hijri: state.hijriDate,
      sky: sky,
      ramadan: season == null
          ? null
          : RamadanMoment.at(season: season, day: today, now: now),
      startQuestion: season == null
          ? null
          : RamadanStartQuestion.at(
              season: season,
              settings: hijri,
              today: today.date,
              maghrib: today[Prayer.maghrib],
              now: now,
            ),
      decorated: season?.inAtmosphereWindow(today.date) ?? false,
      eid: season?.isEidNear(today.date) ?? false,
      dark:
          now.isBefore(today[Prayer.sunrise]) ||
          !now.isBefore(today[Prayer.maghrib]),
    );
  }

  Widget _content(BuildContext context, _Sky info) {
    final now = _now();
    final zone = info.zone ?? const DeviceTimeZone();
    final wallClock = zone.wallClockAt(now);
    final sky = info.sky ?? SkyMoment.byClock(wallClock);
    final hijri = info.hijri;
    final adhkar = widget.adhkar;
    final tracker = _tracker;
    final daily = context.read<DailyHadithService?>();
    final last = _lastRead;

    final below = <Widget>[
      if (widget.khatmaEntry != null) widget.khatmaEntry!,
      if (widget.ramadanEntry != null) widget.ramadanEntry!,
      if (info.decorated && widget.greetingPage != null)
        GreetingHomeEntry(
          eid: info.eid,
          onTap: () => openCardStudio(context, widget.greetingPage!),
        ),
      if (adhkar != null)
        BlocBuilder<AdhkarCubit, AdhkarState>(
          bloc: adhkar,
          builder: (context, state) => state.status == AdhkarStatus.ready
              ? _AdhkarNow(
                  state: state,
                  category: suggestedAdhkar(wallClock),
                  onOpen: (category) => _openAdhkar(adhkar, category),
                )
              : const SizedBox.shrink(),
        ),
      if (daily != null)
        HadithCalendarPage(
          service: daily,
          date: DateTime(wallClock.year, wallClock.month, wallClock.day),
          hijri: hijri,
        ),
      if (last != null && widget.onContinueQuran != null)
        RiwayaInUseBuilder(
          source: widget.riwayat,
          builder: (context, inUse) => _ContinueQuran(
            where: continueAt(context, last, inUse),
            onTap: () => widget.onContinueQuran!(last),
          ),
        ),
      _Tools(
        tools: [
          if (widget.tasbeeh != null)
            _Tool(
              glyph: ToolGlyph.subha,
              label: context.l10n.tasbeehTitle,
              onTap: () => _open(TasbeehPage(repository: widget.tasbeeh!)),
            ),
          if (_prayer != null && info.day != null)
            _Tool(
              glyph: ToolGlyph.qibla,
              label: context.l10n.qiblaHeading,
              onTap: () => _open(
                BlocProvider.value(
                  value: _prayer,
                  child: RepositoryProvider.value(
                    value: widget.prayer!,
                    child: const QiblaPage(),
                  ),
                ),
              ),
            ),
          if (adhkar != null)
            _Tool(
              glyph: ToolGlyph.adhkar,
              label: context.l10n.adhkarTitle,
              onTap: () => _open(
                AdhkarPage(repository: adhkar.repository, cubit: adhkar),
              ),
            ),
          if (widget.prayerLog != null && widget.prayer != null)
            _Tool(
              glyph: ToolGlyph.tracker,
              label: context.l10n.trackerTitle,
              onTap: () => _open(
                TrackerPage(log: widget.prayerLog!, services: widget.prayer!),
              ),
            ),
        ],
      ),
    ];

    return ListView(
      padding: EdgeInsets.zero
          .withBottomInset(context)
          .copyWith(
            bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xxl * 3,
          ),
      children: [
        _Hero(
          lights:
              info.decorated &&
                  context.select<SettingsCubit, bool>(
                    (settings) => settings.state.ramadanLights,
                  )
              ? RamadanLights(
                  lit: info.dark,
                  date: _dateLine(context, wallClock, hijri),
                  haptics: widget.haptics,
                )
              : null,
          sky: sky,
          moon: hijri == null ? null : MoonPhase.ofHijriDay(hijri.day),
          headline: _Headline(
            info: info,
            now: now,
            wallClock: wallClock,
            onChoosePlace: widget.onChoosePlace,
            clock: widget.prayer?.clock ?? const SystemClock(),
            onRamadanPartEnded: _ramadanPartEnded,
            onRamadanStarts: _ramadanStarts,
          ),
          card: tracker == null || info.day == null
              ? null
              : BlocBuilder<TrackerCubit, TrackerState>(
                  bloc: tracker,
                  builder: (context, state) => _DayCard(
                    state: state,
                    next: info.moment,
                    onToggle: (prayer, on) => _toggle(tracker, prayer, on),
                  ),
                ),
        ),
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Always a child, so the parts below keep their state when it is answered.
                if (info.asksToFollow)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: FollowPlaceCard(services: widget.prayer!),
                  )
                else
                  const SizedBox.shrink(),
                for (final part in below) ...[
                  // The preparation entry comes with its own gap: it is empty most of the year.
                  if (!identical(part, widget.ramadanEntry))
                    const SizedBox(height: AppSpacing.xl),
                  part,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _toggle(TrackerCubit tracker, Prayer prayer, bool on) {
    final today = tracker.state.today;
    if (today == null) return;
    // The card always marks today, whatever day the tracker page last showed.
    if (tracker.state.selected != today) tracker.select(today);
    final marked = tracker.state.doneOn(today).length;
    on && marked + 1 == TrackerState.prayers.length
        ? widget.haptics.alignment()
        : widget.haptics.selection();
    tracker.toggle(prayer, on: on);
  }

  void _openAdhkar(AdhkarCubit cubit, AdhkarCategory category) {
    if (cubit.state.allDone(category)) cubit.restart(category);
    _open(
      BlocProvider.value(
        value: cubit,
        child: AdhkarSessionPage(category: category),
      ),
    );
  }
}

/// What the sky and its headline show.
class _Sky {
  const _Sky({
    this.place,
    this.day,
    this.zone,
    this.moment,
    this.hijri,
    this.sky,
    this.ramadan,
    this.startQuestion,
    this.decorated = false,
    this.eid = false,
    this.dark = false,
    this.needsPlace = false,
    this.asksToFollow = false,
  });

  /// Still loading, or there is no prayer section: the sky of the phone's clock, no headline.
  const _Sky.unknown()
    : place = null,
      day = null,
      zone = null,
      moment = null,
      hijri = null,
      sky = null,
      ramadan = null,
      startQuestion = null,
      decorated = false,
      eid = false,
      dark = false,
      needsPlace = false,
      asksToFollow = false;

  final String? place;

  /// Whether to ask if the place should follow the user.
  final bool asksToFollow;
  final PrayerDay? day;
  final TimeZoneRules? zone;
  final PrayerMoment? moment;
  final HijriDate? hijri;
  final SkyMoment? sky;

  /// The part of the fasting day it is now; null outside Ramadan.
  final RamadanMoment? ramadan;

  /// Which day Ramadan starts, while that is still to be asked.
  final RamadanStartQuestion? startQuestion;

  /// Whether these are the days of Ramadan's decorations.
  final bool decorated;

  /// From the last day of Ramadan, when people send Eid greetings.
  final bool eid;

  /// From Maghrib to sunrise, when lights are lit.
  final bool dark;
  final bool needsPlace;
}

/// The sky, with the headline in it and the day's card rising over its foot.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.lights,
    required this.sky,
    required this.moon,
    required this.headline,
    required this.card,
  });

  /// Ramadan's decorations, hung between the sky and the headline.
  final Widget? lights;
  final SkyMoment sky;
  final MoonPhase? moon;
  final Widget headline;
  final Widget? card;

  /// How far the card rises over the sky.
  static const double _overlap = 56;

  /// Room under the headline for the city and the mosque, so no text runs over them.
  static const double _skyline = 92;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final garland = lights == null ? 0 : RamadanLights.garland;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The sky is as tall as the headline needs (taller with large text), and runs on behind
        // the top of the card.
        Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: card == null ? 0 : -_overlap,
              // Every sky is deep at its top, so the clock over it is light; once it has scrolled
              // away the clock goes back to the page's own colour.
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light,
                child: HomeSky(
                  moment: sky,
                  moon: moon,
                  ground: Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
            ),
            if (lights case final lights?) Positioned.fill(child: lights),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: top + garland + 340),
              child: IntrinsicHeight(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    top + garland + AppSpacing.lg,
                    AppSpacing.xl,
                    _skyline,
                  ),
                  child: headline,
                ),
              ),
            ),
          ],
        ),
        if (card != null)
          ContentWidth(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: card,
            ),
          ),
      ],
    );
  }
}

/// The weekday and the Hijri date.
String _dateLine(BuildContext context, DateTime wallClock, HijriDate? hijri) {
  final l10n = context.l10n;
  return [
    weekdayName(l10n, wallClock.weekday),
    if (hijri != null) hijriDateText(l10n, context.digits, hijri),
  ].join(context.apiLanguage == 'ar' ? '، ' : ', ');
}

/// The date and the place over the sky, then the next prayer large, its time and what is left; in
/// Ramadan, the time left to iftar or to the end of suhoor.
class _Headline extends StatelessWidget {
  const _Headline({
    required this.info,
    required this.now,
    required this.wallClock,
    required this.onChoosePlace,
    required this.clock,
    required this.onRamadanPartEnded,
    required this.onRamadanStarts,
  });

  final _Sky info;
  final DateTime now;
  final DateTime wallClock;
  final VoidCallback? onChoosePlace;
  final Clock clock;
  final VoidCallback onRamadanPartEnded;
  final void Function(RamadanStartQuestion question, DateTime first)
  onRamadanStarts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    const ink = Color(0xFFFFFBF2);
    const soft = Color(0xE6FFFBF2);
    final shadow = [
      Shadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 12),
    ];
    final meta = TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: AppTextSize.meta,
      fontWeight: FontWeight.w600,
      color: soft,
      shadows: shadow,
    );
    final date = _dateLine(context, wallClock, info.hijri);

    final moment = info.moment;
    final zone = info.zone;
    Widget? main;
    final ramadan = info.ramadan;
    if (ramadan != null && moment != null && zone != null) {
      main = _RamadanCountdown(
        ramadan: ramadan,
        day: info.day!,
        next: moment,
        zone: zone,
        clock: clock,
        style: meta.copyWith(color: ink),
        onEnded: onRamadanPartEnded,
      );
    } else if (moment != null && zone != null) {
      final name = prayerName(l10n, moment.next);
      final time = formatClock(
        zone.wallClockAt(moment.nextAt),
        arabic: context.apiLanguage == 'ar',
        use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
        digits: digits,
      );
      final left = countdownSpoken(l10n, moment.remaining(now), digits);
      main = Semantics(
        container: true,
        label: l10n.homeNextLabel(left, name, time),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                name,
                style: TextStyle(
                  fontFamily: AppFonts.reading,
                  fontSize: 56,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: ink,
                  shadows: shadow,
                ),
              ),
            ),
            Text(
              '$time · $left',
              style: meta.copyWith(
                fontSize: AppTextSize.body,
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    } else if (info.needsPlace) {
      main = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.homeChoosePlace,
            style: meta.copyWith(
              fontSize: AppTextSize.heading,
              color: ink,
              fontWeight: FontWeight.w700,
              height: 1.5,
            ),
          ),
          if (onChoosePlace != null) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: const Color(0xFF1B2A3A),
                minimumSize: const Size(0, AppSizes.minTouchTarget),
              ),
              onPressed: onChoosePlace,
              icon: const AppIcon(Icons.place_outlined),
              label: Text(l10n.homeChoosePlaceAction),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(date, style: meta),
        if (info.place case final place?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              children: [
                AppIcon(
                  Icons.place_outlined,
                  size: 16,
                  color: soft,
                  shadows: shadow,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    place,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: meta,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xxl),
        const Spacer(),
        ?main,
        if (info.startQuestion case final question?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: RamadanStartCard(
              question: question,
              onAnswer: (first) => onRamadanStarts(question, first),
            ),
          ),
      ],
    );
  }
}

/// The headline of a day of Ramadan: how long to iftar while fasting, "time for iftar" just after
/// Maghrib, and how long suhoor still lasts at night. The next prayer stays under it when it is
/// not the one being counted to.
///
/// Latin digits throughout, as the imsakiya and the home-screen widget have.
class _RamadanCountdown extends StatelessWidget {
  const _RamadanCountdown({
    required this.ramadan,
    required this.day,
    required this.next,
    required this.zone,
    required this.clock,
    required this.style,
    required this.onEnded,
  });

  final RamadanMoment ramadan;
  final PrayerDay day;
  final PrayerMoment next;
  final TimeZoneRules zone;
  final Clock clock;
  final TextStyle style;
  final VoidCallback onEnded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arabic = context.apiLanguage == 'ar';
    const digits = Digits.western;
    String at(Prayer prayer, DateTime time) =>
        '${prayerName(l10n, prayer)} ${formatClock(zone.wallClockAt(time), arabic: arabic, use24Hour: MediaQuery.alwaysUse24HourFormatOf(context), digits: digits)}';

    final iftar = ramadan.phase == RamadanPhase.iftar;
    final maghrib = at(Prayer.maghrib, day[Prayer.maghrib]);
    final (heading, target) = switch (ramadan.phase) {
      RamadanPhase.fasting => (l10n.widgetIftarIn, maghrib),
      RamadanPhase.iftar => (maghrib, null),
      RamadanPhase.night => (
        l10n.widgetSuhoorEndsIn,
        at(Prayer.fajr, ramadan.until),
      ),
    };
    final small = style.copyWith(
      fontSize: AppTextSize.body,
      fontWeight: FontWeight.w700,
    );
    final large = style.copyWith(
      fontSize: 56,
      height: 1.2,
      fontWeight: FontWeight.w700,
    );

    return PrayerCountdown(
      nextAt: ramadan.until,
      clock: clock,
      onReachedZero: onEnded,
      builder: (context, remaining) {
        final now = clock.now();
        final other = next.nextAt == ramadan.until
            ? null
            : '${at(next.next, next.nextAt)} · ${countdownSpoken(l10n, next.remaining(now), digits)}';
        return Semantics(
          container: true,
          label: [
            if (iftar) ...[
              l10n.widgetIftarNow,
              heading,
            ] else
              '$heading ${durationSpoken(l10n, remaining, digits)}',
            ?target,
            ?other,
          ].join(arabic ? '، ' : ', '),
          excludeSemantics: true,
          child: SoftSwitch(
            // A new part of the day, or the second line coming or going.
            part: (ramadan.phase, other == null),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(heading, style: small),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: iftar
                      ? Text(
                          l10n.widgetIftarNow,
                          style: large.copyWith(fontFamily: AppFonts.reading),
                        )
                      : RollingClock(
                          countdownClock(remaining, digits),
                          style: large,
                        ),
                ),
                if (target != null) Text(target, style: small),
                if (other != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x40081A2C),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: const Color(0x4DFFFFFF)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(other, style: style),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Today's five prayers, each with its time and a mark to tap once prayed.
class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.state,
    required this.next,
    required this.onToggle,
  });

  final TrackerState state;
  final PrayerMoment? next;
  final void Function(Prayer prayer, bool on) onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final today = state.today;
    final done = today == null ? const <Prayer>{} : state.doneOn(today);
    final total = TrackerState.prayers.length;
    final all = done.length == total;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Today's own times (the tracker may be showing another day's).
    final times = state.selected == today ? state.times : null;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card + 4),
        border: dark ? Border.all(color: scheme.outlineVariant) : null,
        boxShadow: dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x1F0B2A22),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
                BoxShadow(
                  color: Color(0x290B2A22),
                  blurRadius: 24,
                  spreadRadius: -8,
                  offset: Offset(0, 12),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                all
                    ? l10n.trackerAccepted
                    : l10n.trackerCount(
                        digits.format(done.length),
                        digits.format(total),
                      ),
                style: type.meta.copyWith(
                  fontWeight: FontWeight.w800,
                  color: all ? colors.gold : scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (state.saveFailed) ...[
              const SizedBox(height: AppSpacing.sm),
              StatusBanner(
                message: l10n.trackerSaveFailed,
                kind: StatusKind.warning,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                // Very large text (above 130%): one prayer per row, so names and times keep their
                // size. Up to 130% the five-column row stays and the labels scale down to fit.
                final wide =
                    box.maxWidth / total < 62 * (scale > 1.3 ? scale : 1);
                final marks = [
                  for (final prayer in TrackerState.prayers)
                    _PrayerMark(
                      prayer: prayer,
                      time: times?[prayer],
                      zone: state.zone,
                      done: done.contains(prayer),
                      next: next?.next == prayer,
                      enabled: state.status == TrackerStatus.ready,
                      onTap: (on) => onToggle(prayer, on),
                      wide: wide,
                    ),
                ];
                return wide
                    ? Column(children: marks)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [for (final m in marks) Expanded(child: m)],
                      );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerMark extends StatelessWidget {
  const _PrayerMark({
    required this.prayer,
    required this.time,
    required this.zone,
    required this.done,
    required this.next,
    required this.enabled,
    required this.onTap,
    required this.wide,
  });

  final Prayer prayer;
  final DateTime? time;
  final TimeZoneRules? zone;
  final bool done;

  /// The coming prayer: its column is lifted out.
  final bool next;
  final bool enabled;
  final ValueChanged<bool> onTap;

  /// A whole row (large text) rather than a column.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final name = prayerName(l10n, prayer);
    final clock = time == null || zone == null
        ? null
        : formatClock(
            zone!.wallClockAt(time!),
            arabic: context.apiLanguage == 'ar',
            use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
            digits: context.digits,
          );
    final accent = scheme.primary;
    final mark = AnimatedContainer(
      duration: context.motion(AppMotion.short),
      curve: AppMotion.standard,
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? accent : Colors.transparent,
        border: Border.all(
          color: done
              ? accent
              : next
              ? colors.gold
              : scheme.outline,
          width: 2,
        ),
      ),
      child: done
          ? AppIcon(Icons.check_rounded, size: 18, color: scheme.onPrimary)
          : null,
    );
    final nameText = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: type.body.copyWith(
        fontSize: AppTextSize.meta + 1,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    );
    final clockText = clock == null
        ? null
        : Text(
            clock,
            maxLines: 1,
            style: type.meta.copyWith(
              fontSize: AppTextSize.meta - 1,
              fontWeight: next ? FontWeight.w800 : null,
              color: next ? colors.gold : null,
            ),
          );
    final radius = BorderRadius.circular(AppRadius.control);
    final body = wide
        ? Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(child: nameText),
                if (clockText != null) ...[
                  clockText,
                  const SizedBox(width: AppSpacing.md),
                ],
                mark,
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: nameText),
                if (clockText != null)
                  FittedBox(fit: BoxFit.scaleDown, child: clockText),
                const SizedBox(height: AppSpacing.sm),
                mark,
              ],
            ),
          );
    return Semantics(
      checked: done,
      enabled: enabled,
      label: clock == null ? name : l10n.trackerPrayerLabel(name, clock),
      excludeSemantics: true,
      onTap: enabled ? () => onTap(!done) : null,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: radius,
          color: next ? colors.gold.withValues(alpha: 0.1) : Colors.transparent,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? () => onTap(!done) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTouchTarget,
              ),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

/// The adhkar for this time of day: how many there are and how far they have gone.
class _AdhkarNow extends StatelessWidget {
  const _AdhkarNow({
    required this.state,
    required this.category,
    required this.onOpen,
  });

  final AdhkarState state;
  final AdhkarCategory category;
  final ValueChanged<AdhkarCategory> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final colors = AppColors.of(context);
    final style = AdhkarStyle.of(context, category);
    final total = state.of(category).length;
    final done = state.doneIn(category);
    final complete = state.allDone(category);
    final started = state.said[category] != null;
    final progress = total == 0 ? 0.0 : done / total;
    final status = complete
        ? l10n.homeAdhkarDone
        : started
        ? l10n.homeAdhkarSaid(digits.format(done), digits.format(total))
        : digits.localize(l10n.homeAdhkarCount(total));
    final radius = BorderRadius.circular(AppRadius.card);

    return PressableScale(
      child: Semantics(
        button: true,
        label: '${style.title}، $status',
        excludeSemantics: true,
        onTap: () => onOpen(category),
        child: Material(
          color: colors.hero,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onOpen(category),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: AlignmentDirectional.centerStart.resolve(
                          Directionality.of(context),
                        ),
                        radius: 1.2,
                        colors: [
                          style.accent.withValues(alpha: 0.32),
                          style.accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 3,
                                color: colors.heroAccent,
                                backgroundColor: colors.onHero.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                            ),
                            AppIcon(style.icon, color: colors.onHero),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              style.title,
                              style: TextStyle(
                                fontFamily: AppFonts.ui,
                                fontSize: AppTextSize.heading,
                                fontWeight: FontWeight.w800,
                                color: colors.onHero,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status,
                              style: TextStyle(
                                fontFamily: AppFonts.ui,
                                fontSize: AppTextSize.meta,
                                fontWeight: FontWeight.w600,
                                color: colors.onHeroMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppIcon(
                        // Points forward: mirrored in Arabic by the icon itself.
                        Icons.chevron_right_rounded,
                        color: colors.onHeroMuted,
                      ),
                    ],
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

/// Where the reading stopped, one tap to carry on.
class _ContinueQuran extends StatelessWidget {
  const _ContinueQuran({required this.where, required this.onTap});

  /// Where the reading stopped, in words.
  final String where;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      button: true,
      label: '${l10n.quranContinue}، $where',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                // A bookmark ribbon, where the reading stopped.
                CustomPaint(
                  size: const Size(18, 30),
                  painter: _RibbonPainter(colors.gold),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.quranContinue,
                        style: type.meta.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        where,
                        style: type.body.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: AppTextSize.body + 1,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIcon(
                  // Points forward: mirrored in Arabic by the icon itself.
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(w / 2, h - w * 0.45)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.color != color;
}

class _Tool {
  const _Tool({required this.glyph, required this.label, required this.onTap});

  final ToolGlyph glyph;
  final String label;
  final VoidCallback onTap;
}

/// The everyday tools, side by side, each a square of the same size with its name under it;
/// two to a row when the text is large.
class _Tools extends StatelessWidget {
  const _Tools({required this.tools});

  final List<_Tool> tools;

  @override
  Widget build(BuildContext context) {
    if (tools.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final type = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.homeToolsLabel,
            style: type.meta.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, box) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            final perRow = math.max(
              1,
              math.min(tools.length, box.maxWidth ~/ (84 * scale)),
            );
            final rows = <List<_Tool>>[
              for (var i = 0; i < tools.length; i += perRow)
                tools.skip(i).take(perRow).toList(),
            ];
            return Column(
              children: [
                for (final (i, row) in rows.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.lg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var j = 0; j < perRow; j++)
                        Expanded(
                          child: j < row.length
                              ? _ToolButton(tool: row[j])
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.tool});

  final _Tool tool;

  static const double _tile = 58;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: tool.label,
      excludeSemantics: true,
      onTap: tool.onTap,
      child: InkWell(
        onTap: tool.onTap,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              Container(
                width: _tile,
                height: _tile,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: radius,
                  border: dark
                      ? Border.all(color: scheme.outlineVariant)
                      : null,
                  boxShadow: dark
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x140B2A22),
                            blurRadius: 1,
                            offset: Offset(0, 1),
                          ),
                          BoxShadow(
                            color: Color(0x1F0B2A22),
                            blurRadius: 14,
                            spreadRadius: -6,
                            offset: Offset(0, 6),
                          ),
                        ],
                ),
                alignment: Alignment.center,
                child: ArtIcon(tool.glyph.art, size: 38),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                tool.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: AppTypography.of(context).meta.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
