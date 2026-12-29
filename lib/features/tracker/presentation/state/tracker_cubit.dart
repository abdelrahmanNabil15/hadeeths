import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_date.dart';
import 'package:mynewapp/features/prayer_times/domain/place_follower.dart';
import 'package:mynewapp/features/prayer_times/domain/place_zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_moment.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';

enum TrackerStatus { loading, ready, unavailable }

class TrackerState extends Equatable {
  const TrackerState({
    this.status = TrackerStatus.loading,
    this.days = const [],
    this.selected,
    this.done = const {},
    this.saveFailed = false,
    this.times,
    this.zone,
    this.moment,
    this.hijri,
    this.month,
  });

  final TrackerStatus status;

  /// The days that can be marked: today first, then the six before it.
  final List<DayKey> days;

  final DayKey? selected;

  /// What is marked, per day.
  final Map<DayKey, Set<Prayer>> done;

  /// The last change could not be saved and was taken back.
  final bool saveFailed;

  /// The chosen day's prayer times at the saved place; null without a place, or when they
  /// cannot be calculated there.
  final PrayerDay? times;

  /// The zone of the saved place, to show [times] as local clock times.
  final TimeZoneRules? zone;

  /// Where now falls in today's prayers (which one is current); null without times.
  final PrayerMoment? moment;

  /// The chosen day in the Hijri calendar, when it can be told.
  final HijriDate? hijri;

  /// The first day of the month shown in the month view (this month to begin with). Its marks
  /// are in [done] with the week's.
  final DayKey? month;

  /// Whether the month view can go on to a later month (not past the current one).
  bool get canShowNextMonth {
    final shown = month;
    final now = today;
    return shown != null &&
        now != null &&
        (shown.year < now.year ||
            (shown.year == now.year && shown.month < now.month));
  }

  DayKey? get today => days.isEmpty ? null : days.first;

  Set<Prayer> doneOn(DayKey day) => done[day] ?? const {};

  /// The five prayers, in daily order.
  static final List<Prayer> prayers = [
    for (final p in Prayer.values)
      if (p.isPrayer) p,
  ];

  TrackerState copyWith({
    TrackerStatus? status,
    List<DayKey>? days,
    DayKey? selected,
    Map<DayKey, Set<Prayer>>? done,
    bool? saveFailed,
    PrayerDay? Function()? times,
    HijriDate? Function()? hijri,
    DayKey? month,
  }) => TrackerState(
    status: status ?? this.status,
    days: days ?? this.days,
    selected: selected ?? this.selected,
    done: done ?? this.done,
    saveFailed: saveFailed ?? this.saveFailed,
    times: times == null ? this.times : times(),
    zone: zone,
    moment: moment,
    hijri: hijri == null ? this.hijri : hijri(),
    month: month ?? this.month,
  );

  @override
  List<Object?> get props => [
    status,
    days,
    selected,
    [
      for (final e in done.entries)
        (e.key.id, (e.value.map((p) => p.index).toList()..sort())),
    ],
    saveFailed,
    times,
    moment,
    hijri,
    month,
  ];
}

/// Marking prayers as prayed, for today and the six days before it.
///
/// A mark shows at once and is saved after; if saving fails it is taken back and the screen says
/// so. Saves run one after another in the order of the taps, so quick taps never lose or reorder a
/// change. Which day is "today" is read from the clock in the zone of the saved place (the
/// phone's zone if there is none), so it changes at that place's midnight.
class TrackerCubit extends Cubit<TrackerState> {
  TrackerCubit({required this.log, required this.services})
    : super(const TrackerState()) {
    _changes = services.follower.changes.listen((_) => load());
  }

  /// The user has travelled: the times are those of the new place.
  late final StreamSubscription<PlaceChange> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  final PrayerLogRepository log;
  final PrayerServices services;

  /// Saves wait for the one before them.
  Future<void> _saves = Future.value();

  static const dayCount = 7;

  /// The saved place and settings, read by [load].
  PrayerPreferences? _preferences;

  /// The prayer times for [day] at the saved place, if there is one.
  PrayerDay? _timesFor(DayKey day) {
    final preferences = _preferences;
    final place = preferences?.location;
    if (preferences == null || place == null) return null;
    final result = services.calculator.calculate(
      location: place.point,
      date: day.date,
      settings: preferences.settings,
    );
    return result is Success<PrayerDay> ? result.value : null;
  }

  /// [day] in the Hijri calendar. Today's changes at Maghrib, as on the prayer screen.
  HijriDate? _hijriFor(DayKey day, PrayerDay? times, {required bool today}) {
    final preferences = _preferences;
    if (preferences == null) return null;
    try {
      if (today && times != null) {
        return hijriDateAt(
          converter: services.hijri,
          settings: preferences.hijri,
          day: times,
          now: services.clock.now(),
        );
      }
      return services.hijri.convert(day.date, preferences.hijri);
    } on Object {
      return null;
    }
  }

  /// Reads today's date and what is saved. Also called when the app comes back to the front, so
  /// a new day appears without leaving the screen. The chosen day is kept if it is still shown.
  Future<void> load() async {
    try {
      final preferences = await services.preferences.load();
      _preferences = preferences;
      final place = preferences.location;
      final zone = place == null ? const DeviceTimeZone() : zoneForPlace(place);
      final now = services.clock.now();
      final today = DayKey.fromWallClock(zone.wallClockAt(now));
      final days = [for (var i = 0; i < dayCount; i++) today.addDays(-i)];
      // The month shown is kept across reloads unless it is now in the future.
      final thisMonth = DayKey(today.year, today.month, 1);
      final kept = state.month;
      final month = kept != null && !kept.isAfter(thisMonth) ? kept : thisMonth;
      final from = month.isBefore(days.last) ? month : days.last;
      final done = await log.between(from, today);
      if (isClosed) return;
      final keep = state.selected;
      final selected = keep != null && days.contains(keep) ? keep : today;
      final todayTimes = _timesFor(today);
      PrayerMoment? moment;
      if (todayTimes != null) {
        try {
          moment = PrayerMoment.at(todayTimes, now);
        } on ArgumentError {
          moment = null;
        }
      }
      final times = selected == today ? todayTimes : _timesFor(selected);
      emit(
        TrackerState(
          status: TrackerStatus.ready,
          days: days,
          selected: selected,
          done: done,
          times: times,
          zone: place == null ? null : zone,
          moment: moment,
          hijri: _hijriFor(selected, times, today: selected == today),
          month: month,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(const TrackerState(status: TrackerStatus.unavailable));
    }
  }

  void select(DayKey day) {
    if (state.days.contains(day)) {
      final times = _timesFor(day);
      emit(
        state.copyWith(
          selected: day,
          saveFailed: false,
          times: () => times,
          hijri: () => _hijriFor(day, times, today: day == state.today),
        ),
      );
    }
  }

  /// Shows the month [delta] months from the one shown (never past the current month), and
  /// reads its marks. The week's own marks are not replaced, since they may hold a change that is
  /// still being saved. If the month cannot be read it is shown without marks.
  Future<void> showMonth(int delta) async {
    final shown = state.month;
    final today = state.today;
    if (shown == null || today == null || delta == 0) return;
    final first = DateTime.utc(shown.year, shown.month + delta);
    final month = DayKey(first.year, first.month, 1);
    if (month.isAfter(DayKey(today.year, today.month, 1))) return;
    emit(state.copyWith(month: month));
    final next = DateTime.utc(month.year, month.month + 1);
    final last = DayKey.fromWallClock(next).addDays(-1);
    final Map<DayKey, Set<Prayer>> read;
    try {
      read = await log.between(month, last.isAfter(today) ? today : last);
    } on Object {
      return;
    }
    if (isClosed) return;
    final week = state.days.toSet();
    emit(
      state.copyWith(
        done: {
          ...state.done,
          for (final e in read.entries)
            if (!week.contains(e.key)) e.key: e.value,
        },
      ),
    );
  }

  /// Marks or unmarks [prayer] on the chosen day.
  Future<void> toggle(Prayer prayer, {required bool on}) {
    final day = state.selected;
    if (day == null ||
        !prayer.isPrayer ||
        state.status != TrackerStatus.ready) {
      return Future.value();
    }
    _setLocally(day, prayer, on: on);
    emit(state.copyWith(saveFailed: false));
    final save = _saves.then((_) async {
      try {
        await log.setDone(day, prayer, done: on);
      } on Object {
        if (isClosed) return;
        _setLocally(day, prayer, on: !on);
        emit(state.copyWith(saveFailed: true));
      }
    });
    _saves = save;
    return save;
  }

  void _setLocally(DayKey day, Prayer prayer, {required bool on}) {
    final done = {
      for (final e in state.done.entries) e.key: {...e.value},
    };
    final set = done[day] ??= {};
    on ? set.add(prayer) : set.remove(prayer);
    if (set.isEmpty) done.remove(day);
    emit(state.copyWith(done: done));
  }

  /// Removes everything recorded, on every day.
  Future<void> deleteAll() async {
    await _saves;
    try {
      await log.deleteAll();
      if (isClosed) return;
      emit(state.copyWith(done: const {}, saveFailed: false));
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(saveFailed: true));
    }
  }
}
