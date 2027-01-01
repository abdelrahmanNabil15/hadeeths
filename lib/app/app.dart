import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mynewapp/app/app_dependencies.dart';
import 'package:mynewapp/app/first_run_gate.dart';
import 'package:mynewapp/app/khatma_widget_snapshot.dart';
import 'package:mynewapp/app/ramadan_wiring.dart';
import 'package:mynewapp/app/reminder_coordinator.dart';
import 'package:mynewapp/app/review_wiring.dart';
import 'package:mynewapp/app/shell/app_shell.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/platform/home_widget_bridge.dart';
import 'package:mynewapp/core/platform/review_gateway.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/app_update/presentation/force_update_gate.dart';
import 'package:mynewapp/features/bag/presentation/pages/bag_page.dart';
import 'package:mynewapp/features/categories/domain/categories_repository.dart';
import 'package:mynewapp/features/categories/presentation/pages/home_page.dart';
import 'package:mynewapp/features/categories/presentation/state/categories_cubit.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_service.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_store.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/greetings/presentation/pages/greeting_studio_page.dart';
import 'package:mynewapp/features/hadiths/domain/hadiths_repository.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_home_entry.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_reader_bar.dart';
import 'package:mynewapp/features/prayer_times/domain/place_follower.dart';
import 'package:mynewapp/features/qada/presentation/pages/qada_page.dart';
import 'package:mynewapp/features/quran/domain/quran_structure.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/reader_companion.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/imsakiya_page.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/ramadan_hub_page.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_home_entry.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_more_section.dart';
import 'package:mynewapp/features/search/domain/search_repository.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/tips/presentation/tip_host.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/features/verse_video/domain/verse_video_services.dart';
import 'package:mynewapp/l10n/l10n.dart';

class MyApp extends StatefulWidget {
  /// [dependencies] lets tests and previews supply fakes; production passes
  /// [AppDependencies.live]. [initialSettings] are the saved preferences, loaded before the
  /// first frame so the app never flashes the wrong language or theme.
  const MyApp({
    super.key,
    required this.dependencies,
    this.initialSettings = const AppSettings(),
  });

  final AppDependencies dependencies;
  final AppSettings initialSettings;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  // Built once: a new ThemeData on every rebuild never compares equal to the last, which made the
  // theme animate on each settings change.
  final _updateStore = InAppReviewBridge(appStoreId: sakinaAppStoreId);
  final _lightTheme = AppTheme.light();
  final _darkTheme = AppTheme.dark();

  /// Changed after "Delete all my data": a new key gives the app a fresh navigator and fresh
  /// screens, so nothing still on screen shows data that no longer exists.
  int _generation = 0;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// The root navigator, so the rating logic can look at the hadith home screen it returned to.
  ///
  /// A new one after "Delete all my data": one key must never carry the old navigator (and the
  /// page it showed) into the fresh app.
  var _navigator = GlobalKey<NavigatorState>();

  /// Told when the user is back on the hadith home screen without a bottom navigation (the shell
  /// does the same for its first section).
  late var _homeReturn = HomeReturnObserver(_backOnHome);

  /// The user is back on the hadith home screen: the rating prompt may ask now, if everything
  /// holds at this moment.
  void _backOnHome() => requestOnHomeReturn(
    widget.dependencies.reviewIfEnabled,
    _navigator.currentContext,
  );

  /// Kept here (not only in the tree) so that deleting all data can reset it.
  late final SettingsCubit _settings = SettingsCubit(
    widget.dependencies.settings,
    widget.initialSettings,
  );

  /// Goes on while the app is open, whatever page is shown.
  late final RecitationDownloadsCubit? _downloads = widget.dependencies
      .buildRecitationDownloads();

  WidgetBuilder? _bagPage(AppDependencies deps) => deps.bagIfEnabled == null
      ? null
      : (_) => BagPage(
          repository: deps.bagIfEnabled!,
          daysToRamadan: comingRamadanDaysFor(deps.prayer),
        );

  WidgetBuilder? _qadaPage(AppDependencies deps) => deps.qadaIfEnabled == null
      ? null
      : (_) => QadaPage(
          repository: deps.qadaIfEnabled!,
          reminders: deps.qadaReminders,
          nextRamadanDays: nextRamadanDaysFor(deps.prayer),
        );

  WidgetBuilder? _imsakiyaPage(AppDependencies deps) =>
      deps.prayer == null || !deps.features.ramadanPrep
      ? null
      : (_) => ImsakiyaPage(
          preferences: deps.prayer!.preferences,
          calculator: deps.prayer!.calculator,
          hijri: deps.prayer!.hijri,
          clock: deps.prayer!.clock,
          sharer: deps.imageSharerIfEnabled,
        );

  /// The preparation hub, listing the items that are available; null when the set is off.
  WidgetBuilder? _ramadanHub(AppDependencies deps) => !deps.features.ramadanPrep
      ? null
      : (_) => RamadanHubPage(
          clock: _clockOf(deps),
          bag: deps.bagIfEnabled,
          qada: deps.qadaIfEnabled,
          facts: ramadanFactsFor(deps.prayer),
          bagPage: _bagPage(deps),
          qadaPage: _qadaPage(deps),
          imsakiyaPage: _imsakiyaPage(deps),
          greetingPage: _greetingPage(deps),
        );

  /// The greeting cards; null while Ramadan's features or image sharing are off.
  WidgetBuilder? _greetingPage(AppDependencies deps) {
    final store = deps.greetingStore;
    final sharer = deps.imageSharerIfEnabled;
    final on = deps.features.ramadanMode || deps.features.ramadanPrep;
    if (!on || store == null || sharer == null) return null;
    return (_) => GreetingStudioPage(
      store: store,
      sharer: sharer,
      isEid: eidNearFor(deps.prayer),
    );
  }

  /// The clock the prayer section reads, so every part agrees on the day.
  Clock _clockOf(AppDependencies deps) =>
      deps.prayer?.clock ?? const SystemClock();

  /// Ramadan's rows under More.
  Widget? _ramadanSection(AppDependencies deps) {
    final hub = _ramadanHub(deps);
    if (hub == null) return null;
    return RamadanMoreSection(
      clock: _clockOf(deps),
      facts: ramadanFactsFor(deps.prayer),
      hubPage: hub,
      imsakiyaPage: _imsakiyaPage(deps),
      qadaPage: _qadaPage(deps),
      greetingPage: _greetingPage(deps),
    );
  }

  /// The preparation entry on Home; it needs the bag to offer its card.
  Widget? _ramadanEntry(AppDependencies deps) {
    final hub = _ramadanHub(deps);
    final bag = _bagPage(deps);
    if (hub == null || bag == null) return null;
    return RamadanHomeEntry(
      clock: _clockOf(deps),
      bag: deps.bagIfEnabled,
      qada: deps.qadaIfEnabled,
      facts: ramadanFactsFor(deps.prayer),
      hubPage: hub,
      bagPage: bag,
    );
  }

  /// The khatma's card on Home; the shell gives it the way to open the mushaf.
  Widget Function(ValueChanged<VerseRef>? open, Listenable openRequests)?
  _khatmaEntry(AppDependencies deps) {
    final repository = deps.khatmaIfEnabled;
    if (repository == null) return null;
    final structure = QuranStructure.madinah;
    return (open, openRequests) => KhatmaHomeEntry(
      repository: repository,
      openRequests: openRequests,
      seasonOf: khatmaSeasonFor(deps.prayer),
      lastReadPage: () async {
        final place = await deps.quranUserData?.lastRead();
        return place == null ? null : structure.pageOf(place);
      },
      onRead: open == null
          ? null
          : (page) {
              // A khatma is counted in pages, so it is read in the paged mushaf.
              _settings.setQuranReadingMode(QuranReadingMode.mushaf);
              open(structure.pageStart(page));
            },
    );
  }

  /// The khatma under the mushaf page, counting the pages read.
  ReaderCompanion? _readerCompanion(AppDependencies deps) {
    final repository = deps.khatmaIfEnabled;
    return repository == null
        ? null
        : (place) => KhatmaReaderBar(repository: repository, place: place);
  }

  Future<bool> _eraseAll() async {
    var ok = await widget.dependencies.eraser.eraseAll();
    try {
      await _downloads?.eraseAll();
    } on Object {
      ok = false;
    }
    if (!ok || !mounted) return ok;
    await _settings.resetToDefaults();
    setState(() {
      _generation++;
      _navigator = GlobalKey<NavigatorState>();
      _homeReturn = HomeReturnObserver(_backOnHome);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messengerContext = _messenger.currentContext;
      if (messengerContext == null) return;
      _messenger.currentState?.showSnackBar(
        SnackBar(content: Text(messengerContext.l10n.deleteAllDone)),
      );
    });
    return true;
  }

  /// Prayer reminders are rebuilt from what is saved whenever the app starts or comes back, so they
  /// are right after a restart, a new day, or a change of clock, time zone or language.
  void _reconcileReminders() {
    final prayer = widget.dependencies.prayer;
    if (prayer != null && widget.dependencies.features.prayer) {
      unawaited(prayer.reminders.reconcile());
    }
  }

  StreamSubscription<PlaceChange>? _placeChanges;

  /// The saved times show at once; if the user has travelled they change a moment later.
  void _followPlace() {
    final prayer = widget.dependencies.prayer;
    if (prayer != null && widget.dependencies.features.prayer) {
      unawaited(prayer.follower.refresh());
    }
  }

  void _onPlaceChange(PlaceChange change) {
    final messengerContext = _messenger.currentContext;
    if (change != PlaceChange.moved || messengerContext == null) return;
    _messenger.currentState?.showSnackBar(
      SnackBar(content: Text(messengerContext.l10n.placeUpdated)),
    );
  }

  /// Places asked for from outside the app: the one it was launched for, then any later ones. A
  /// tap on a home-screen widget names a section; a `sakina://` link (a store event) names a page.
  /// Nothing is asked until the shell listens, and a new shell (after "delete all") listens anew.
  static Stream<ShellRequest> _requestsFrom(HomeWidgetBridge bridge) async* {
    ShellRequest? request(String? route) => switch (route) {
      'prayer' => const ShellRequest(ShellTab.prayer),
      // Today's wird, with the way to go on reading, is on Home.
      'khatma' => const ShellRequest(ShellTab.home),
      'sakina://ramadan' => const ShellRequest(
        ShellTab.home,
        page: ShellPage.ramadan,
      ),
      'sakina://khatma' => const ShellRequest(
        ShellTab.home,
        page: ShellPage.khatma,
      ),
      _ => null,
    };
    final first = request(
      await bridge.takeLaunchRoute().catchError((Object _) => null),
    );
    if (first != null) yield first;
    await for (final route in bridge.routes) {
      final next = request(route);
      if (next != null) yield next;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconcileReminders();
      _followPlace();
      _downloads?.wake();
    }
    // The home screen is about to be seen: pages may have been read.
    if (state == AppLifecycleState.hidden) unawaited(_updateKhatmaWidget());
  }

  /// A convenience like the prayer widget: when it fails, the widget keeps what it had.
  Future<void> _updateKhatmaWidget() async {
    final deps = widget.dependencies;
    final bridge = deps.homeWidget;
    if (bridge == null) return;
    try {
      final repository = deps.khatmaIfEnabled;
      if (repository == null) return await bridge.updateKhatma(null);
      final khatmas = await repository.load();
      final language = ReminderCoordinator.languageFor(
        await deps.settings.load(),
        ReminderEnvironment.current(),
      );
      await bridge.updateKhatma(
        buildKhatmaWidgetSnapshot(
          khatma: khatmas.where((k) => k.isActive).firstOrNull,
          l10n: lookupAppLocalizations(Locale(language)),
          today: DayKey.fromWallClock(DateTime.now()),
        ),
      );
    } on Object {
      // Written again the next time the app is left.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.close();
    unawaited(_placeChanges?.cancel());
    unawaited(_downloads?.close());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reconcileReminders();
    _placeChanges = widget.dependencies.prayer?.follower.changes.listen(
      _onPlaceChange,
    );
    _followPlace();
    unawaited(_updateKhatmaWidget());
    unawaited(_downloads?.start());
    // The saved choice is applied before anything is fetched.
    widget.dependencies.cache.enabled = widget.initialSettings.offlineCopies;
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<CategoriesRepository>.value(value: deps.categories),
        RepositoryProvider<HadithsRepository>.value(value: deps.hadiths),
        RepositoryProvider<SearchRepository>.value(value: deps.search),
        RepositoryProvider<ResponseCache>.value(value: deps.cache),
        // Nullable on purpose: screens show the bookmark only when favourites are available.
        RepositoryProvider<FavoritesRepository?>.value(
          value: deps.favoritesIfEnabled,
        ),
        // Nullable on purpose: without it a hadith is shared as text only, as in the released app.
        RepositoryProvider<ImageSharer?>.value(
          value: deps.imageSharerIfEnabled,
        ),
        // Nullable on purpose: only where verse films can be made.
        RepositoryProvider<VerseVideoServices?>.value(
          value: deps.verseVideosIfEnabled,
        ),
        // Nullable on purpose: only where recitations can be downloaded.
        RepositoryProvider<RecitationDownloadsCubit?>.value(value: _downloads),
        // Nullable on purpose: the hadith of the day and its memory exist only with their section on.
        RepositoryProvider<DailyHadithStore?>.value(
          value: deps.dailyHadithIfEnabled,
        ),
        RepositoryProvider<DailyHadithService?>.value(
          value: deps.dailyHadithServiceIfEnabled,
        ),
      ],
      child: MushafFontsScope(
        fonts: deps.quranFonts,
        child: ReaderCompanionScope(
          companion: _readerCompanion(deps),
          child: BlocProvider.value(
            value: _settings,
            child: BlocListener<SettingsCubit, AppSettings>(
              listenWhen: (previous, current) =>
                  previous.offlineCopies != current.offlineCopies,
              listener: (context, settings) {
                deps.cache.enabled = settings.offlineCopies;
                // Turning saved copies off also removes what is already on the device.
                if (!settings.offlineCopies) deps.cache.clear();
              },
              child: BlocListener<SettingsCubit, AppSettings>(
                // The words and numerals of a reminder follow the language and numeral settings. The
                // settings are saved a moment after they change, so wait for that before rebuilding.
                listenWhen: (previous, current) =>
                    previous.language != current.language ||
                    previous.digits != current.digits,
                listener: (context, settings) => Future<void>.delayed(
                  const Duration(milliseconds: 400),
                  _reconcileReminders,
                ),
                child: BlocBuilder<SettingsCubit, AppSettings>(
                  builder: (context, settings) {
                    final languageCode = settings.language.code;
                    return MaterialApp(
                      key: ValueKey(_generation),
                      scaffoldMessengerKey: _messenger,
                      navigatorKey: _navigator,
                      navigatorObservers: deps.features.usesShell
                          ? const []
                          : [_homeReturn],
                      onGenerateTitle: (context) => context.l10n.appName,
                      theme: _lightTheme,
                      darkTheme: _darkTheme,
                      themeMode: switch (settings.theme) {
                        ThemePreference.system => ThemeMode.system,
                        ThemePreference.light => ThemeMode.light,
                        ThemePreference.dark => ThemeMode.dark,
                      },
                      locale: languageCode == null
                          ? null
                          : Locale(languageCode),
                      localizationsDelegates: const [
                        AppLocalizations.delegate,
                        GlobalMaterialLocalizations.delegate,
                        GlobalWidgetsLocalizations.delegate,
                        GlobalCupertinoLocalizations.delegate,
                      ],
                      // Arabic is listed first and is the fallback for any other device language.
                      supportedLocales: AppLocalizations.supportedLocales,
                      // One category tree for the whole app, above the navigator so it survives
                      // navigation. It is keyed by language: a language change reloads the tree.
                      builder: (context, child) {
                        final language = context.apiLanguage;
                        final arabicIndic = switch (settings.digits) {
                          DigitStyle.automatic => language == 'ar',
                          DigitStyle.arabicIndic => true,
                          DigitStyle.western => false,
                        };
                        final updateGate = deps.updateGate;
                        // The clock's colour for every page; one with something dark at its
                        // top (the sky on Home) says so itself.
                        child = AnnotatedRegion<SystemUiOverlayStyle>(
                          value: Theme.of(
                            context,
                          ).appBarTheme.systemOverlayStyle!,
                          child: TipScope(store: deps.tips, child: child!),
                        );
                        Widget app = DigitScope(
                          digits: Digits(arabicIndic: arabicIndic),
                          child: ReviewScope(
                            actions: deps.reviewIfEnabled,
                            child: BlocProvider(
                              key: ValueKey(language),
                              create: (context) => CategoriesCubit(
                                context.read<CategoriesRepository>(),
                                language: language,
                              )..load(),
                              child: child,
                            ),
                          ),
                        );
                        // A build the owner no longer supports is replaced by an "update" page.
                        if (updateGate != null) {
                          app = ForceUpdateGate(
                            gateway: updateGate,
                            store: _updateStore,
                            child: app,
                          );
                        }
                        return app;
                      },
                      // The first page is an app route too, so the page under a pushed one is not
                      // moved by a different transition.
                      onGenerateRoute: (settings) => appRoute<void>(
                        settings: settings,
                        builder: (_) => deps.features.usesShell
                            ? FirstRunGate(
                                services: deps.firstRunServices,
                                child: AppShell(
                                  features: deps.features,
                                  prayer: deps.prayer,
                                  prayerLog: deps.prayerLog,
                                  tasbeeh: deps.tasbeeh,
                                  adhkar: deps.adhkar,
                                  favorites: deps.favoritesIfEnabled,
                                  onDeleteAll: _eraseAll,
                                  ramadanSection: _ramadanSection(deps),
                                  ramadanEntry: _ramadanEntry(deps),
                                  greetingPage: _greetingPage(deps),
                                  khatmaEntry: _khatmaEntry(deps),
                                  ramadanPage: _ramadanHub(deps),
                                  requests: deps.homeWidget == null
                                      ? null
                                      : _requestsFrom(deps.homeWidget!),
                                  onHomeReturn: _backOnHome,
                                  quran: deps.quran,
                                  quranLines: deps.quranLines,
                                  quranRiwayat: deps.quranRiwayat,
                                  quranUserData: deps.quranUserData,
                                  quranContent: deps.quranContentIfEnabled,
                                  quranAudioPlayerFactory:
                                      deps.quranAudioPlayerFactoryIfEnabled,
                                ),
                              )
                            : const HomePage(),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
