import 'package:mynewapp/core/notifications/planned_notification.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/prayer_times/domain/ramadan_reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/salawat_settings.dart';

/// Turns calculated days and the user's reminder choices into notification candidates for the
/// shared planner.
abstract final class ReminderPlanBuilder {
  /// How many days ahead are scheduled. Seven days of six reminders is far below the 64
  /// notifications iOS will hold; the rest is added the next time the app is opened.
  static const horizon = Duration(days: 7);

  /// Salawat reminders are planned this many days ahead (today included), so that with prayer
  /// reminders they stay under the iOS limit; the rest is added each time the app is opened.
  static const salawatDays = 2;

  /// Priority of prayer reminders: kept first when the platform limit forces a choice.
  static const prayerPriority = 10;

  /// Priority of the Ramadan reminders: below prayers, above the optional ones.
  static const ramadanPriority = 8;

  /// Keys of the Ramadan reminders.
  static const iftarKey = 'iftar';
  static const suhoorKey = 'suhoor';

  /// Priority of salawat reminders: below prayers, so they can never push a prayer reminder out.
  static const salawatPriority = 5;

  /// Priority of the weekly make-up fasts reminder: the lowest, so it can never push out a prayer
  /// or a salawat reminder.
  static const qadaPriority = 3;

  /// Key, weekday and time of the weekly make-up fasts reminder (Friday, 5 pm on the phone's clock).
  static const qadaKey = 'qada_weekly';
  static const qadaWeekday = DateTime.friday;
  static const qadaMinuteOfDay = 17 * 60;

  /// Key of a salawat reminder at its time, and of the optional one before it.
  static const salawatKey = 'salawat';
  static const salawatSoonKey = 'salawat_soon';

  /// One candidate per chosen time per day, [ReminderSettings.leadMinutes] before it.
  ///
  /// [contentSignature] describes everything that decides what the notification says (language,
  /// numerals, clock style, place zone, sound, vibration, lead); when it changes the notification is
  /// replaced in place.
  static List<NotificationCandidate> candidates({
    required Iterable<PrayerDay> days,
    required ReminderSettings settings,
    required String contentSignature,
  }) {
    final lead = Duration(minutes: settings.leadMinutes);
    return [
      for (final day in days)
        for (final prayer in settings.active)
          NotificationCandidate(
            kind: NotificationKind.prayer,
            key: prayer.name,
            fireAt: day[prayer].subtract(lead),
            priority: prayerPriority,
            respectsQuietHours: false,
            signature: contentSignature,
          ),
    ];
  }

  /// The wake-up alarm: one candidate per day, [ReminderSettings.wakeUpMinutes] before Fajr. Like a
  /// prayer reminder it is never dropped or moved by quiet hours. Nothing while it is off.
  static List<NotificationCandidate> wakeUpCandidates({
    required Iterable<PrayerDay> days,
    required ReminderSettings settings,
    required String contentSignature,
  }) {
    if (!settings.enabled || !settings.wakeUp) return const [];
    final lead = Duration(minutes: settings.wakeUpMinutes);
    return [
      for (final day in days)
        NotificationCandidate(
          kind: NotificationKind.wakeUp,
          key: Prayer.fajr.name,
          fireAt: day[Prayer.fajr].subtract(lead),
          priority: prayerPriority,
          respectsQuietHours: false,
          signature: contentSignature,
        ),
    ];
  }

  /// The reminders of Ramadan, for the days of [days] that are fasted ([isFast]): before Maghrib,
  /// and before that day's Fajr. Quiet hours do not hold them back: suhoor is in the night, and the
  /// user asked for it at that time.
  static List<NotificationCandidate> ramadanCandidates({
    required Iterable<PrayerDay> days,
    required bool Function(DateTime date) isFast,
    required RamadanReminderSettings settings,
    required String signature,
  }) {
    if (!settings.active) return const [];
    NotificationCandidate before(String key, DateTime time, int minutes) =>
        NotificationCandidate(
          kind: NotificationKind.ramadan,
          key: key,
          fireAt: time.subtract(Duration(minutes: minutes)),
          priority: ramadanPriority,
          respectsQuietHours: false,
          signature: signature,
        );
    return [
      for (final day in days)
        if (isFast(day.date)) ...[
          if (settings.suhoor)
            before(suhoorKey, day[Prayer.fajr], settings.suhoorMinutes),
          if (settings.iftar)
            before(
              iftarKey,
              day[Prayer.maghrib],
              RamadanReminderSettings.iftarMinutes,
            ),
        ],
    ];
  }

  /// Salawat reminders for today and the next day, at the chosen times on the phone's clock ([zone]),
  /// each with its optional earlier reminder. They respect quiet hours. Times already passed are
  /// left to the planner, which drops them.
  static List<NotificationCandidate> salawatCandidates({
    required SalawatSettings settings,
    required TimeZoneRules zone,
    required DateTime now,
    required String signature,
  }) {
    if (!settings.enabled) return const [];
    final today = zone.localDateAt(now);
    final lead = Duration(minutes: settings.leadMinutes);
    return [
      for (var day = 0; day < salawatDays; day++)
        for (final minute in settings.minutesOfDay) ...[
          ..._salawatAt(
            zone.utcFromWallClock(
              today.add(Duration(days: day, minutes: minute)),
            ),
            lead,
            signature,
          ),
        ],
    ];
  }

  static List<NotificationCandidate> _salawatAt(
    DateTime at,
    Duration lead,
    String signature,
  ) => [
    NotificationCandidate(
      kind: NotificationKind.salawat,
      key: salawatKey,
      fireAt: at,
      priority: salawatPriority,
      signature: signature,
    ),
    if (lead > Duration.zero)
      NotificationCandidate(
        kind: NotificationKind.salawat,
        key: salawatSoonKey,
        fireAt: at.subtract(lead),
        priority: salawatPriority,
        signature: signature,
      ),
  ];

  /// The weekly make-up fasts reminder: the next two Fridays at [qadaMinuteOfDay] on the phone's
  /// clock ([zone]); the planner keeps the ones inside its horizon. It respects quiet hours. Nothing
  /// unless [wanted].
  static List<NotificationCandidate> qadaCandidates({
    required bool wanted,
    required TimeZoneRules zone,
    required DateTime now,
    required String signature,
  }) {
    if (!wanted) return const [];
    final today = zone.localDateAt(now);
    return [
      for (var day = 0; day < 15; day++)
        if (today.add(Duration(days: day)).weekday == qadaWeekday)
          NotificationCandidate(
            kind: NotificationKind.qada,
            key: qadaKey,
            fireAt: zone.utcFromWallClock(
              today.add(Duration(days: day, minutes: qadaMinuteOfDay)),
            ),
            priority: qadaPriority,
            signature: signature,
          ),
    ];
  }
}
