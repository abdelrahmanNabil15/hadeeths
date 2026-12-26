import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/app/app.dart';
import 'package:mynewapp/app/app_dependencies.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/prayer_wiring.dart';
import 'package:mynewapp/app/qada_reminders.dart';
import 'package:mynewapp/app/quran_wiring.dart';
import 'package:mynewapp/app/review_coordinator.dart';
import 'package:mynewapp/app/review_wiring.dart';
import 'package:mynewapp/core/cache/file_response_cache.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/licences.dart';
import 'package:mynewapp/core/logging/app_bloc_observer.dart';
import 'package:mynewapp/core/platform/app_version_source.dart';
import 'package:mynewapp/core/platform/device_channel.dart';
import 'package:mynewapp/core/platform/home_widget_bridge.dart';
import 'package:mynewapp/core/platform/review_gateway.dart';
import 'package:mynewapp/features/app_review/data/prefs_review_store.dart';
import 'package:mynewapp/features/app_update/data/remote_config_update_gateway.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/firebase_options.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) Bloc.observer = AppBlocObserver();
  registerFontLicences();

  // The navigation bar's liquid glass. Where the engine has no backdrop shader (Skia, on older
  // Android phones) it is drawn as frosted lite glass instead. The lens shaders compile while the
  // rest starts, so the first frame already shows glass; if they cannot, the bar is frosted.
  LiquidGlassEngine.liteGlassOnSkia = true;
  final glassShaders = LiquidGlassShaders.ensureLoaded().catchError((
    Object error,
  ) {
    if (kDebugMode) debugPrint('glass shaders unavailable: $error');
  });

  // Firebase is set up for Android, iOS and web only. If it cannot start (an unsupported
  // platform, a bad config) the app still runs; nothing here depends on it yet.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on Object catch (error) {
    if (kDebugMode) debugPrint('firebase unavailable: $error');
  }

  // Saved copies live in the app's private storage (not the OS-clearable cache folder), so
  // opened hadiths stay readable offline. Only this app can read them.
  final support = await getApplicationSupportDirectory();
  final cache = SwitchableResponseCache(
    FileResponseCache(
      Directory('${support.path}${Platform.pathSeparator}saved_copies'),
    ),
  );

  // The user's own data. If it cannot be opened the app still works; features that need it
  // report that storage is unavailable.
  UserDatabase? userData;
  try {
    userData = UserDatabase.openFile(
      File(
        '${support.path}${Platform.pathSeparator}user_data${Platform.pathSeparator}user_data.db',
      ),
    );
    if (kDebugMode) {
      debugPrint(
        'user database ready (opened at schema v${userData.migratedFrom}, '
        'recovered: ${userData.recoveredFrom != null})',
      );
    }
  } on Object catch (error) {
    if (kDebugMode) debugPrint('user database unavailable: $error');
  }

  final preferences = await SharedPreferences.getInstance();
  final features = FeatureFlags.fromEnvironment();
  // The home-screen widget shows the next prayer; it is offered only with the prayer section.
  final homeWidget = Platform.isAndroid || Platform.isIOS
      ? MethodChannelHomeWidgetBridge()
      : null;
  if (homeWidget != null) {
    unawaited(homeWidget.setEnabled(features.prayer).catchError((Object _) {}));
  }
  // The reminders read the saved language and numerals through the app's own settings
  // repository, which exists once the dependencies are built; they only look when asked, later.
  late final AppDependencies dependencies;
  final prayer = buildPrayerServices(
    preferences: preferences,
    loadAppSettings: () => dependencies.settings.load(),
    homeWidget: features.prayer ? homeWidget : null,
    ramadanMode: features.ramadanMode,
    // Android can use a downloaded recording as the reminder's sound; iOS cannot, but can still
    // download one and play it in the app (see docs/ADHAN_SOUNDS.md).
    adhanSounds: features.adhanSounds && (Platform.isAndroid || Platform.isIOS),
    // The weekly make-up fasts reminder is planned with the prayer reminders, by the same service.
    qadaReminderWanted: features.ramadanPrep
        ? qadaReminderWantedFor(preferences: preferences, userData: userData)
        : null,
  );
  // Asking for a rating (Android and iOS only). It leaves a due prayer and a download alone.
  final review = features.inAppReview && (Platform.isAndroid || Platform.isIOS)
      ? ReviewCoordinator(
          store: PrefsReviewStore(preferences),
          gateway: InAppReviewBridge(appStoreId: sakinaAppStoreId),
          versions: MethodChannelAppVersionSource(),
          canInterrupt: reviewCanInterrupt(
            prayer: features.prayer ? prayer : null,
          ),
        )
      : null;
  if (review != null) unawaited(review.start().catchError((Object _) {}));
  dependencies = AppDependencies.live(
    preferences: preferences,
    prayer: prayer,
    review: review,
    updateGate: Platform.isAndroid || Platform.isIOS
        ? RemoteConfigUpdateGateway()
        : null,
    homeWidget: features.prayer ? homeWidget : null,
    cache: cache,
    userData: userData,
    features: features,
    quran: buildQuranSource(),
    quranLines: buildMushafLinesSource(),
    quranRiwayat: buildRiwayaSource(),
    quranFonts: buildQcfFonts(support),
    recitations: buildRecitationLibrary(
      support,
      const MethodChannelDeviceStorage(),
    ),
  );
  // Saved language, theme and the offline setting are known before the first frame.
  final settings = await dependencies.settings.load();
  await glassShaders;
  runApp(MyApp(dependencies: dependencies, initialSettings: settings));
  // The sura-name and basmala fonts appear on nearly every mushaf page: fetch them while the app
  // opens, so the first page read is already in the printed script.
  final quranFonts = dependencies.quranFonts;
  if (features.quran && quranFonts != null) warmMushafFonts(quranFonts);
}
