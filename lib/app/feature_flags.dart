import 'package:flutter/foundation.dart';

/// Which Phase 3 sections are switched on in this build.
///
/// Debug and profile builds have everything on ([FeatureFlags.all]); the iOS and Android release
/// builds ship [FeatureFlags.store]. With every flag off the app opens straight on the hadith home
/// screen with no bottom navigation.
///
/// To have everything on in a release build too:
/// `flutter run --release --dart-define=HADEETHS_PREVIEW_SECTIONS=true`.
class FeatureFlags {
  const FeatureFlags({
    this.quran = false,
    this.prayer = false,
    this.favorites = false,
    this.shareCards = false,
    this.dailyHadith = false,
    this.adhanSounds = false,
    this.inAppReview = false,
    this.quranTranslations = false,
    this.quranTafsir = false,
    this.quranTranslationSearch = false,
    this.quranAudio = false,
    this.quranQiraat = false,
    this.quranRiwayat = false,
    this.khatma = false,
    this.ramadanMode = false,
    this.ramadanPrep = false,
    this.verseVideos = false,
  });

  /// Everything on (previews and tests).
  const FeatureFlags.all()
    : quran = true,
      prayer = true,
      favorites = true,
      shareCards = true,
      dailyHadith = true,
      adhanSounds = true,
      inAppReview = true,
      quranTranslations = true,
      quranTafsir = true,
      quranTranslationSearch = true,
      quranAudio = true,
      quranQiraat = true,
      quranRiwayat = true,
      khatma = true,
      ramadanMode = true,
      ramadanPrep = true,
      verseVideos = true;

  /// What the App Store build ships: everything except the qira'at comparison, whose proxy
  /// route answers 502 in production (turn it on here once that route works), and the other readings.
  const FeatureFlags.store()
    : quran = true,
      prayer = true,
      favorites = true,
      shareCards = true,
      dailyHadith = true,
      adhanSounds = true,
      inAppReview = true,
      quranTranslations = true,
      quranTafsir = true,
      quranTranslationSearch = true,
      quranAudio = true,
      quranQiraat = false,
      quranRiwayat = false,
      khatma = true,
      ramadanMode = true,
      ramadanPrep = true,
      verseVideos = false;

  /// Every iOS and Android release build gets [FeatureFlags.store], however it was started (Flutter,
  /// an Xcode archive or the release workflow), unless `HADEETHS_PREVIEW_SECTIONS` is given. Debug and
  /// profile builds have everything on.
  factory FeatureFlags.fromEnvironment() {
    if (!kReleaseMode ||
        const bool.fromEnvironment('HADEETHS_PREVIEW_SECTIONS')) {
      return const FeatureFlags.all();
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android) {
      return const FeatureFlags.store();
    }
    return const FeatureFlags();
  }

  final bool quran;
  final bool prayer;

  /// Favourite hadiths: the bookmark on a hadith and the list under More. The list lives under
  /// More, so favourites are only offered together with the bottom navigation.
  final bool favorites;

  /// Sharing a hadith as an image. Off in the released app, where sharing stays text only.
  final bool shareCards;

  /// The hadith of the day on the home screen, with its setting.
  final bool dailyHadith;

  /// Downloadable adhan recordings as the sound of the prayer reminders (Android 10 and later).
  /// Off until the owner has confirmed the right to offer the recordings (`docs/ADHAN_SOUNDS.md`).
  final bool adhanSounds;

  /// Asking the system to show its rating sheet at the right moment, and a "Rate" entry that opens the
  /// store page. Off until the implementation has been reviewed (`docs/IN_APP_REVIEW.md`).
  final bool inAppReview;

  /// Translations under each verse in the Quran reader's verse-by-verse layout, fetched through
  /// hadeeths' own proxy (`docs/QURAN_API_REFACTOR_PLAN.md`). Off until reviewed on a device.
  final bool quranTranslations;

  /// Tafsir (scholarly commentary) reachable per verse in verse-by-verse mode, fetched through
  /// the same proxy. Independent of [quranTranslations]: either can be on without the other.
  /// Off until reviewed on a device.
  final bool quranTafsir;

  /// Searching inside the reader's chosen translation edition (the Quran Foundation Search API,
  /// additive to the always-on on-device Arabic search). Only meaningful together with
  /// [quranTranslations], since there is no translation to search without it. Off until reviewed
  /// on a device.
  final bool quranTranslationSearch;

  /// A per-verse "Listen" action and a persistent mini player, playing a chosen reciter's
  /// recitation through the same proxy. Foreground playback only for this version -- no
  /// lock-screen controls or background-audio entitlement yet (deliberately deferred, see
  /// `docs/QURAN_API_REFACTOR_PLAN.md` flag D). Off until reviewed on a device.
  final bool quranAudio;

  /// A per-verse "Qira'at variations" action, showing the approved recitation-variant comparison
  /// for that verse through the same proxy. Most verses have none; the sheet says so rather than
  /// not offering the action, since whether a verse has variations is itself not obvious to a
  /// reader. Off until reviewed on a device.
  final bool quranQiraat;

  /// Reading the Quran in Warsh or Qalun. Off in `store` until a scholar has reviewed them.
  final bool quranRiwayat;

  /// Khatma (completion plan) with its daily wird. Its iOS widget is in the bundle whatever this says
  /// (`docs/RELEASE.md`).
  final bool khatma;

  /// Ramadan mode on Home and the Ramadan decor, switched on automatically from the Hijri date.
  final bool ramadanMode;

  /// The preparation set: hub, imsakiya, Ramadan bag and qada counter. The hub shows in the weeks
  /// before Ramadan, the imsakiya in Ramadan too, and the qada counter all year.
  final bool ramadanPrep;

  /// Films of verses, made on the phone to be shared (`docs/VERSE_VIDEO.md`). Off in `store` until the
  /// owner has tried them on a real phone.
  final bool verseVideos;

  /// The bottom navigation appears once there is more than the hadith home to switch to.
  bool get usesShell => quran || prayer;
}
