import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/app.dart';
import 'package:mynewapp/app/app_dependencies.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/review_coordinator.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/platform/home_widget_bridge.dart';
import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_store.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/domain/settings_repository.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

import 'fake_backend.dart';

/// Settings kept in memory; counts how often they were saved.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this.stored = const AppSettings()]);

  AppSettings stored;
  int saves = 0;

  @override
  Future<AppSettings> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    saves++;
    stored = settings;
  }
}

AppDependencies testDependencies(
  FakeBackend api, {
  SettingsRepository? settings,
  SwitchableResponseCache? cache,
  FeatureFlags features = const FeatureFlags(),
  PrayerServices? prayer,
  PrayerLogRepository? prayerLog,
  TasbeehRepository? tasbeeh,
  AdhkarRepository? adhkar,
  FavoritesRepository? favorites,
  UserDatabase? userData,
  QuranSource? quran,
  RiwayaSource? quranRiwayat,
  QuranUserData? quranUserData,
  KhatmaRepository? khatma,
  BagRepository? bag,
  TipStore? tips,
  QadaRepository? qada,
  QuranContentRepository? quranContent,
  QuranAudioPlayer Function()? quranAudioPlayerFactory,
  RecitationLibrary? recitations,
  RecitationDownloadsStore? recitationDownloads,
  ImageSharer? imageSharer,
  GreetingStore? greetingStore,
  VideoLookStore? videoLookStore,
  VideoEncoder? videoEncoder,
  DailyHadithStore? dailyHadith,
  HomeWidgetBridge? homeWidget,
  ReviewCoordinator? review,
  bool firstRun = false,
}) => AppDependencies(
  categories: api,
  hadiths: api,
  search: api,
  settings: settings ?? InMemorySettingsRepository(),
  cache: cache ?? SwitchableResponseCache(InMemoryResponseCache()),
  features: features,
  prayer: prayer,
  prayerLog: prayerLog,
  tasbeeh: tasbeeh,
  adhkar: adhkar,
  favorites: favorites,
  userData: userData,
  quran: quran,
  quranRiwayat: quranRiwayat,
  quranUserData: quranUserData,
  khatma: khatma,
  bag: bag,
  tips: tips,
  qada: qada,
  quranContent: quranContent,
  quranAudioPlayerFactory: quranAudioPlayerFactory,
  recitations: recitations,
  recitationDownloads: recitationDownloads,
  imageSharer: imageSharer ?? const SystemImageSharer(),
  greetingStore: greetingStore,
  videoLookStore: videoLookStore,
  videoEncoder: videoEncoder,
  dailyHadith: dailyHadith,
  homeWidget: homeWidget,
  review: review,
  firstRun: firstRun,
);

/// Starts the app against [api].
///
/// [locale] pins the device language (the default test locale is English); [settings] are the
/// saved preferences. A new key per launch means pumping a second app in one test starts
/// from scratch.
Future<void> pumpApp(
  WidgetTester tester,
  FakeBackend api, {
  String locale = 'ar',
  AppSettings settings = const AppSettings(),
  SettingsRepository? repository,
  bool settle = true,
  FeatureFlags features = const FeatureFlags(),
  PrayerServices? prayer,
  PrayerLogRepository? prayerLog,
  TasbeehRepository? tasbeeh,
  AdhkarRepository? adhkar,
  FavoritesRepository? favorites,
  UserDatabase? userData,
  QuranSource? quran,
  RiwayaSource? quranRiwayat,
  QuranUserData? quranUserData,
  KhatmaRepository? khatma,
  BagRepository? bag,
  TipStore? tips,
  QadaRepository? qada,
  QuranContentRepository? quranContent,
  QuranAudioPlayer Function()? quranAudioPlayerFactory,
  RecitationLibrary? recitations,
  RecitationDownloadsStore? recitationDownloads,
  ImageSharer? imageSharer,
  GreetingStore? greetingStore,
  VideoLookStore? videoLookStore,
  VideoEncoder? videoEncoder,
  DailyHadithStore? dailyHadith,
  HomeWidgetBridge? homeWidget,
  ReviewCoordinator? review,
  bool firstRun = false,
}) async {
  tester.platformDispatcher.localesTestValue = [Locale(locale)];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    MyApp(
      key: UniqueKey(),
      dependencies: testDependencies(
        api,
        settings: repository ?? InMemorySettingsRepository(settings),
        features: features,
        prayer: prayer,
        prayerLog: prayerLog,
        tasbeeh: tasbeeh,
        adhkar: adhkar,
        favorites: favorites,
        userData: userData,
        quran: quran,
        quranRiwayat: quranRiwayat,
        quranUserData: quranUserData,
        khatma: khatma,
        bag: bag,
        tips: tips,
        qada: qada,
        quranContent: quranContent,
        quranAudioPlayerFactory: quranAudioPlayerFactory,
        recitations: recitations,
        recitationDownloads: recitationDownloads,
        imageSharer: imageSharer,
        greetingStore: greetingStore,
        videoLookStore: videoLookStore,
        videoEncoder: videoEncoder,
        dailyHadith: dailyHadith,
        homeWidget: homeWidget,
        review: review,
        firstRun: firstRun,
      ),
      initialSettings: settings,
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Selects the hadith section. The app opens on the home section; most flows start from the
/// hadiths. Does nothing when the app has no bottom bar (no section switched on).
Future<void> openHadiths(WidgetTester tester) async {
  final tab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.byWidgetPredicate(
      (w) => w is Text && (w.data == 'الأحاديث' || w.data == 'Hadiths'),
    ),
  );
  if (tab.evaluate().isEmpty) return;
  await tester.tap(tab.first);
  await tester.pumpAndSettle();
}

/// A small phone: 360x640 logical pixels.
void useSmallPhone(WidgetTester tester, {double textScale = 1.0}) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Scrolls [finder] into view, then taps it (cards sit below the fold at large text).
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) =>
    tapVisible(tester, find.text(text).first);

/// Taps the app bar's back button. (`tester.pageBack()` looks for the English tooltip.)
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

/// Scrolls the first list until [finder] has been built, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  // The first scrollable is the page's own; a text field on the page brings a second one.
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  // A row that has just scrolled in may still be under the floating navigation bar.
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
