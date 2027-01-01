import 'package:mynewapp/app/review_coordinator.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_store.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/domain/settings_repository.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

/// "Delete all my data": everything the app keeps on the phone about the user.
///
/// In order: scheduled reminders are cancelled first (so nothing fires for a place that is about
/// to be forgotten), then the saved place and prayer choices, the user's own database (tracker,
/// counter, favourites), the saved copies of opened content, and finally the app settings. Every
/// step is tried even if an earlier one fails, and the result says whether all of them worked.
class UserDataEraser {
  UserDataEraser({
    required this.settings,
    required this.cache,
    this.userData,
    this.prayer,
    this.dailyHadith,
    this.review,
    this.qadaReminder,
    this.greeting,
    this.videoLook,
    this.tips,
  });

  final SettingsRepository settings;
  final ResponseCache cache;
  final UserDatabase? userData;
  final PrayerServices? prayer;

  /// The hadith of the day's memory (opened categories, picks, history).
  final DailyHadithStore? dailyHadith;

  /// The rating prompt's memory (days of use, counts, requests made).
  final ReviewCoordinator? review;

  /// The weekly make-up fasts reminder choice.
  final QadaReminderStore? qadaReminder;

  /// The name greeting cards are signed with, and their last look.
  final GreetingStore? greeting;

  /// The last look of a verse film.
  final VideoLookStore? videoLook;

  /// Which tips were shown.
  final TipStore? tips;

  /// True when every step succeeded.
  Future<bool> eraseAll() async {
    var ok = true;
    Future<void> step(Future<void> Function() run) async {
      try {
        await run();
      } on Object {
        ok = false;
      }
    }

    final prayer = this.prayer;
    if (prayer != null) {
      await step(prayer.reminders.cancelAll);
      await step(prayer.preferences.clear);
    }
    final userData = this.userData;
    if (userData != null) await step(() async => userData.clearUserTables());
    final dailyHadith = this.dailyHadith;
    if (dailyHadith != null) await step(dailyHadith.clear);
    final review = this.review;
    if (review != null) await step(review.forget);
    final qadaReminder = this.qadaReminder;
    if (qadaReminder != null) await step(qadaReminder.clear);
    final tips = this.tips;
    if (tips != null) await step(tips.clear);
    final greeting = this.greeting;
    if (greeting != null) await step(greeting.clear);
    final videoLook = this.videoLook;
    if (videoLook != null) await step(videoLook.clear);
    await step(cache.clear);
    await step(() => settings.save(AppSettings.firstLaunch));
    return ok;
  }
}
