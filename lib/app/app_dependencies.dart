import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/qada_reminders.dart';
import 'package:mynewapp/app/ramadan_wiring.dart';
import 'package:mynewapp/app/review_coordinator.dart';
import 'package:mynewapp/app/user_data_eraser.dart';
import 'package:mynewapp/core/cache/cached_fetcher.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/network/hadeeth_client.dart';
import 'package:mynewapp/core/network/quran_content_client.dart';
import 'package:mynewapp/core/platform/device_channel.dart';
import 'package:mynewapp/core/platform/home_widget_bridge.dart';
import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/share/video_sharer.dart';
import 'package:mynewapp/features/adhkar/data/asset_adhkar_repository.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/app_update/domain/update_gateway.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/categories/data/categories_remote_data_source.dart';
import 'package:mynewapp/features/categories/data/categories_repository_impl.dart';
import 'package:mynewapp/features/categories/domain/categories_repository.dart';
import 'package:mynewapp/features/daily_hadith/data/prefs_daily_hadith_store.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_service.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_store.dart';
import 'package:mynewapp/features/favorites/data/favorites_repository_impl.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/greetings/data/greeting_store_impl.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/hadiths/data/hadiths_remote_data_source.dart';
import 'package:mynewapp/features/hadiths/data/hadiths_repository_impl.dart';
import 'package:mynewapp/features/hadiths/domain/hadiths_repository.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/data/prefs_qada_reminder_store.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/quran/data/just_audio_quran_player.dart';
import 'package:mynewapp/features/quran/data/prefs_recitation_downloads_store.dart';
import 'package:mynewapp/features/quran/data/quran_content_remote_data_source.dart';
import 'package:mynewapp/features/quran/data/quran_content_repository_impl.dart';
import 'package:mynewapp/features/quran/data/quran_user_data_impl.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/search/data/search_remote_data_source.dart';
import 'package:mynewapp/features/search/data/search_repository_impl.dart';
import 'package:mynewapp/features/search/domain/search_repository.dart';
import 'package:mynewapp/features/settings/data/settings_repository_impl.dart';
import 'package:mynewapp/features/settings/domain/settings_repository.dart';
import 'package:mynewapp/features/tasbeeh/data/tasbeeh_repository_impl.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tips/data/prefs_tip_store.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tracker/data/prayer_log_repository_impl.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/features/verse_video/data/verse_voice_source_impl.dart';
import 'package:mynewapp/features/verse_video/data/video_look_store_impl.dart';
import 'package:mynewapp/features/verse_video/data/word_timings_impl.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's repositories, built once at startup and handed to the widget tree through
/// `RepositoryProvider`. Tests construct this with fakes instead of calling [live].
class AppDependencies {
  const AppDependencies({
    required this.categories,
    required this.hadiths,
    required this.search,
    required this.settings,
    required this.cache,
    this.userData,
    this.features = const FeatureFlags(),
    this.prayer,
    this.prayerLog,
    this.tasbeeh,
    this.qada,
    this.bag,
    this.khatma,
    this.qadaReminderStore,
    this.greetingStore,
    this.videoLookStore,
    this.videoEncoder,
    this.wordTimings,
    this.qadaReminders,
    this.adhkar,
    this.favorites,
    this.quran,
    this.quranLines,
    this.quranRiwayat,
    this.quranFonts,
    this.quranUserData,
    this.quranContent,
    this.quranAudioPlayerFactory,
    this.recitations,
    this.recitationDownloads,
    this.tips,
    this.device,
    this.imageSharer = const SystemImageSharer(),
    this.dailyHadith,
    this.homeWidget,
    this.review,
    this.updateGate,
    this.firstRun = false,
  });

  /// Production wiring: the content repositories share one HTTP client and one saved-copy
  /// cache. Search is never cached (it needs the server's current index).
  factory AppDependencies.live({
    required SharedPreferences preferences,
    required SwitchableResponseCache cache,
    HadeethClient? client,
    QuranContentClient? quranContentClient,
    UserDatabase? userData,
    FeatureFlags features = const FeatureFlags(),
    PrayerServices? prayer,
    HomeWidgetBridge? homeWidget,
    QuranSource? quran,
    MushafLinesSource? quranLines,
    RiwayaSource? quranRiwayat,
    MushafPageFonts? quranFonts,
    RecitationLibrary? recitations,
    ReviewCoordinator? review,
    UpdateGateway? updateGate,
  }) {
    final http = client ?? HadeethClient();
    final fetcher = CachedFetcher(cache);
    // Shares the hadith content's cache: its paths (editions/..., translations/...) never
    // collide with HadeethEnc's (categories/list, hadeeths/list, ...).
    final quranContentHttp = quranContentClient ?? QuranContentClient();
    final quranContentSource = HttpQuranContentRemoteDataSource(
      quranContentHttp,
      fetcher,
    );
    return AppDependencies(
      categories: CategoriesRepositoryImpl(
        HttpCategoriesRemoteDataSource(http, fetcher),
      ),
      hadiths: HadithsRepositoryImpl(
        HttpHadithsRemoteDataSource(http, fetcher),
      ),
      search: SearchRepositoryImpl(HttpSearchRemoteDataSource(http)),
      settings: SettingsRepositoryImpl(preferences),
      cache: cache,
      userData: userData,
      features: features,
      prayer: prayer,
      prayerLog: userData == null
          ? null
          : SqlitePrayerLogRepository(userData.db),
      tasbeeh: userData == null ? null : SqliteTasbeehRepository(userData.db),
      qada: userData == null ? null : SqliteQadaRepository(userData.db),
      bag: userData == null ? null : SqliteBagRepository(userData.db),
      khatma: userData == null ? null : SqliteKhatmaRepository(userData.db),
      qadaReminderStore: PrefsQadaReminderStore(preferences),
      greetingStore: GreetingStoreImpl(preferences),
      videoLookStore: VideoLookStoreImpl(preferences),
      videoEncoder: const ChannelVideoEncoder(),
      wordTimings: WordTimingsImpl(quranContentSource),
      tips: PrefsTipStore(preferences),
      qadaReminders: prayer == null || !features.ramadanPrep
          ? null
          : SystemQadaReminders(
              store: PrefsQadaReminderStore(preferences),
              services: prayer,
            ),
      adhkar: AssetAdhkarRepository(loadString: rootBundle.loadString),
      favorites: userData == null
          ? null
          : SqliteFavoritesRepository(userData.db),
      dailyHadith: PrefsDailyHadithStore(preferences),
      homeWidget: homeWidget,
      quran: quran,
      quranLines: quranLines,
      quranRiwayat: quranRiwayat,
      quranFonts: quranFonts,
      quranUserData: userData == null ? null : SqliteQuranUserData(userData.db),
      quranContent: QuranContentRepositoryImpl(quranContentSource),
      quranAudioPlayerFactory: JustAudioQuranPlayer.new,
      recitations: recitations,
      recitationDownloads: PrefsRecitationDownloadsStore(preferences),
      device: const MethodChannelDeviceStorage(),
      review: review,
      updateGate: updateGate,
      firstRun: true,
    );
  }

  final CategoriesRepository categories;
  final HadithsRepository hadiths;
  final SearchRepository search;
  final SettingsRepository settings;

  /// Saved copies of opened content; switched on and off by the user's setting.
  final SwitchableResponseCache cache;

  /// The user's own data (favourites, tracker, ...). `null` when it could not be opened;
  /// features that need it must then show an unavailable state rather than crash.
  final UserDatabase? userData;

  /// Which Phase 3 sections are switched on. All off in a normal build.
  final FeatureFlags features;

  /// Prayer times (Phase 3B). `null` in tests that do not exercise them.
  final PrayerServices? prayer;

  /// Which prayers the user marked as prayed (the tracker). `null` when the user database
  /// could not be opened; the tracker is then not offered.
  final PrayerLogRepository? prayerLog;

  /// The tasbeeh counter's storage; `null` when the user database could not be opened.
  final TasbeehRepository? tasbeeh;

  /// The make-up fasts counter's storage; `null` when the user database could not be opened.
  final QadaRepository? qada;
  final BagRepository? bag;

  /// The khatmas' storage; `null` when the user database could not be opened.
  final KhatmaRepository? khatma;

  /// Which features have introduced themselves; null shows no tips.
  final TipStore? tips;

  /// The weekly make-up fasts reminder choice; cleared by "Delete all my data".
  final QadaReminderStore? qadaReminderStore;

  /// The last greeting card's look and signature; cleared by "Delete all my data".
  final GreetingStore? greetingStore;

  /// What the verse films are made with: their last look, the phone's encoder, and when each word is
  /// heard.
  final VideoLookStore? videoLookStore;
  final VideoEncoder? videoEncoder;
  final WordTimings? wordTimings;

  /// The weekly reminder as the make-up fasts screen uses it; null without the prayer section's
  /// reminder service or while the preparation set is off.
  final QadaReminders? qadaReminders;

  /// The bundled adhkar; `null` in tests that do not use them.
  final AdhkarRepository? adhkar;

  /// Favourite hadith ids; `null` when the user database could not be opened.
  final FavoritesRepository? favorites;

  /// The verified Quran text (Phase 3E); `null` in tests that do not use it.
  final QuranSource? quran;

  /// The 15-line Madinah mushaf's lines; without them the reader runs each page as one paragraph.
  final MushafLinesSource? quranLines;
  final RiwayaSource? quranRiwayat;

  /// The printed mushaf's QCF V2 page fonts, fetched when first needed; without them (tests, or
  /// offline before a page was ever opened) the 15-line pages are set in the bundled Hafs font.
  final MushafPageFonts? quranFonts;

  /// Last-read place and bookmarks; `null` when the user database could not be opened.
  final QuranUserData? quranUserData;

  /// Translation, tafsir and recitation-audio editions and content, through hadeeths' own
  /// backend proxy; `null` in tests that do not use it. Never the verse text itself.
  final QuranContentRepository? quranContent;

  /// Builds a fresh audio player for the reader's mini player; a factory, not a shared instance,
  /// since each `SuraReaderPage` owns and disposes its own player. `null` in tests that do not
  /// use it.
  final QuranAudioPlayer Function()? quranAudioPlayerFactory;

  /// The recitations kept on the device, and what is chosen and left to download.
  final RecitationLibrary? recitations;
  final RecitationDownloadsStore? recitationDownloads;
  final DeviceStorage? device;

  /// Opens the system share sheet with images.
  final ImageSharer imageSharer;

  /// What the hadith of the day remembers (opened categories, picks, history); `null` in tests that do
  /// not use it.
  final DailyHadithStore? dailyHadith;

  /// The home-screen widgets (Android and iOS); `null` elsewhere and while the prayer section is off.
  final HomeWidgetBridge? homeWidget;

  /// Rating: the rules and memory behind the system's rating sheet; `null` in tests that do not use it.
  final ReviewCoordinator? review;

  /// The check for a build that is too old to keep running; `null` where there is none (tests, and
  /// platforms other than Android and iOS).
  final UpdateGateway? updateGate;

  /// Whether the app opens on the first run (place, then reminders) while no prayer place is
  /// saved. On in the real app; tests that open the app directly leave it off.
  final bool firstRun;

  /// The prayer services for the first run: only when it is on and the prayer section exists.
  PrayerServices? get firstRunServices =>
      firstRun && features.prayer && features.usesShell ? prayer : null;

  /// Rating as the screens should see it: only when its feature is on.
  ReviewCoordinator? get reviewIfEnabled =>
      features.inAppReview ? review : null;

  /// The store as the screens should see it: only when its section is on.
  DailyHadithStore? get dailyHadithIfEnabled =>
      features.dailyHadith ? dailyHadith : null;

  /// Chooses the hadith of the day; only when its section is on.
  DailyHadithService? get dailyHadithServiceIfEnabled {
    final store = dailyHadithIfEnabled;
    return store == null
        ? null
        : DailyHadithService(
            categories: categories,
            hadiths: hadiths,
            store: store,
          );
  }

  /// Image sharing as the screens should see it: only when its section is on.
  ImageSharer? get imageSharerIfEnabled =>
      features.shareCards && features.usesShell ? imageSharer : null;

  /// Translations, tafsir, recitation-audio and Qira'at content as the reader should see it: the
  /// repository itself is available once any one of those flags is on; each flag then decides
  /// independently, inside the reader, whether its own entry point (translation, tafsir, audio,
  /// Qira'at) is actually shown.
  QuranContentRepository? get quranContentIfEnabled =>
      features.quranTranslations ||
          features.quranTafsir ||
          features.quranAudio ||
          features.quranQiraat
      ? quranContent
      : null;

  /// The audio player factory as the reader should see it: only when its section is on.
  QuranAudioPlayer Function()? get quranAudioPlayerFactoryIfEnabled =>
      features.quranAudio ? quranAudioPlayerFactory : null;

  /// The video studio, only when its section is on. Without recitation its films are silent.
  VerseVideoServices? get verseVideosIfEnabled {
    final store = videoLookStore, encoder = videoEncoder;
    if (!features.verseVideos || store == null || encoder == null) return null;
    Future<Directory> folder() async => Directory(
      '${(await getTemporaryDirectory()).path}'
      '${Platform.pathSeparator}verse_video',
    );
    final library = recitations, content = quranContent, times = wordTimings;
    final recited =
        features.quranAudio &&
        library != null &&
        content != null &&
        times != null;
    return VerseVideoServices(
      encoder: encoder,
      store: store,
      sharer: const SystemVideoSharer(),
      folder: folder,
      voices: recited
          ? VerseVoiceSourceImpl(
              repository: content,
              library: library,
              timings: times,
              encoder: encoder,
              folder: folder,
            )
          : null,
      player: quranAudioPlayerFactoryIfEnabled,
      occasionDay: occasionDayFor(prayer),
    );
  }

  /// Downloads of recitations, where recitation is on and there is somewhere to keep them.
  RecitationDownloadsCubit? buildRecitationDownloads() {
    final library = recitations;
    final store = recitationDownloads;
    final content = quranContent;
    if (!features.quranAudio ||
        library == null ||
        store == null ||
        content == null) {
      return null;
    }
    return RecitationDownloadsCubit(
      library: library,
      repository: content,
      store: store,
      metered: () async => device?.metered(),
    );
  }

  /// Favourites as the screens should see them: only when their section is on and the bottom
  /// navigation exists.
  /// Deletes everything the app keeps about the user.
  UserDataEraser get eraser => UserDataEraser(
    settings: settings,
    cache: cache,
    userData: userData,
    prayer: prayer,
    dailyHadith: dailyHadith,
    review: review,
    qadaReminder: qadaReminderStore,
    greeting: greetingStore,
    videoLook: videoLookStore,
    tips: tips,
  );

  /// The make-up fasts counter, when the preparation set is on.
  QadaRepository? get qadaIfEnabled => features.ramadanPrep ? qada : null;

  BagRepository? get bagIfEnabled => features.ramadanPrep ? bag : null;

  KhatmaRepository? get khatmaIfEnabled => features.khatma ? khatma : null;

  FavoritesRepository? get favoritesIfEnabled =>
      features.favorites && features.usesShell ? favorites : null;
}
