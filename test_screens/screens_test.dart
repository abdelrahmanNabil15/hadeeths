// Renders the main screens with fake data and the real fonts, and saves them as PNG files for visual
// review (not part of the normal test run, which only covers `test/`).
//
//   flutter test test_screens/screens_test.dart --dart-define=SHOTS=before
//
// Images land in `build/screens/<SHOTS>/<config>/`. Category and hadith texts are the placeholder
// fixtures used by the tests, never real religious text.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/adhkar/data/asset_adhkar_repository.dart';
import 'package:mynewapp/features/daily_hadith/data/prefs_daily_hadith_store.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/search/presentation/widgets/search_entry.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_counter.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/adhan_fakes.dart';
import '../test/support/fake_backend.dart';
import '../test/support/fixtures.dart';
import '../test/support/prayer_fakes.dart';
import '../test/support/quran_fakes.dart';
import '../test/support/test_app.dart';
import '../test/support/tracker_fakes.dart';

const _set = String.fromEnvironment('SHOTS', defaultValue: 'latest');

/// `--dart-define=REAL_QURAN=true` draws the Quran screens from the app's own bundled file (read
/// from disk, never copied into a test) to judge the page's look; the default is the placeholder text.
const _realQuran = bool.fromEnvironment('REAL_QURAN');

class _FileQuranSource implements QuranSource {
  @override
  Future<QuranText> load() async => QuranText.parseTanzil(
    File('assets/quran/quran-uthmani.txt').readAsStringSync(),
  );
}

class _Config {
  const _Config(
    this.locale,
    this.theme, {
    this.textScale = 1.0,
    this.size = const Size(390, 844),
    this.label = '',
  });

  final String locale;
  final ThemePreference theme;
  final double textScale;

  /// Logical size of the screen.
  final Size size;
  final String label;

  String get name =>
      '${locale}_${theme.name}${textScale == 1.0 ? '' : '_x${textScale.toStringAsFixed(0)}'}$label';
}

const _configs = [
  _Config('ar', ThemePreference.light),
  _Config('ar', ThemePreference.dark),
  _Config('en', ThemePreference.light),
  _Config('en', ThemePreference.dark),
  _Config('ar', ThemePreference.light, textScale: 2.0),
  _Config('en', ThemePreference.light, size: Size(1024, 768), label: '_tablet'),
];

class _Favorites implements FavoritesRepository {
  final ids = <String>['100', '101'];

  @override
  Future<bool> contains(String hadithId) async => ids.contains(hadithId);

  @override
  Future<void> setFavorite(String hadithId, {required bool favorite}) async {
    ids.remove(hadithId);
    if (favorite) ids.insert(0, hadithId);
  }

  @override
  Future<List<String>> all() async => [...ids];

  @override
  Future<void> clear() async => ids.clear();
}

class _Tasbeeh implements TasbeehRepository {
  TasbeehCounter stored = const TasbeehCounter(count: 21, target: 33);

  @override
  Future<TasbeehCounter> load() async => stored;

  @override
  Future<void> save(TasbeehCounter counter) async => stored = counter;
}

class _NoSharer implements ImageSharer {
  @override
  Future<void> shareText(String text) async {}

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async {}
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
      );
    }
    await loader.load();
  }

  await load('Cairo', ['assets/fonts/Cairo.ttf']);
  await load('Amiri', [
    'assets/fonts/Amiri-Regular.ttf',
    'assets/fonts/Amiri-Bold.ttf',
  ]);
  await load('AmiriQuran', ['assets/fonts/AmiriQuran.ttf']);
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      'D:/StudioProjects/Flutter/flutter';
  await load('MaterialIcons', [
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

PrayerPreferences _cairo() {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  return PrayerPreferences().withLocation(cairo.toLocation('ar'));
}

/// Some marked prayers through October, so the tracker's week and month have something to show.
InMemoryPrayerLog _markedLog() {
  const five = [
    Prayer.fajr,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];
  final log = InMemoryPrayerLog();
  for (var day = 1; day <= 9; day++) {
    final count = [5, 3, 5, 4, 5, 2, 5, 5, 2][day - 1];
    log.data[DayKey(2026, 10, day)] = five.take(count).toSet();
  }
  return log;
}

void main() {
  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await _loadFonts();
  });

  // The released build: every section flag off, no bottom navigation.
  for (final theme in [ThemePreference.light, ThemePreference.dark]) {
    testWidgets('released home ${theme.name}', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, FakeBackend(), settings: AppSettings(theme: theme));
      await tester.pumpAndSettle();
      final view = tester.binding.renderViews.first;
      final layer = view.debugLayer! as OffsetLayer;
      await tester.runAsync(() async {
        final image = await layer.toImage(
          Offset.zero & tester.view.physicalSize,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/screens/$_set/released/home_${theme.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }

  for (final config in _configs) {
    testWidgets('screens ${config.name}', (tester) async {
      tester.view.physicalSize = config.size * 2;
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = config.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final l10n = lookupAppLocalizations(Locale(config.locale));
      final dir = 'build/screens/$_set/${config.name}';
      var index = 0;

      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final view = tester.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        // The root layer is already in physical pixels.
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final number = (++index).toString().padLeft(2, '0');
          File('$dir/${number}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      Future<void> tap(Finder finder) async {
        // Rows below the fold of a lazy list are not built until scrolled to.
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            200,
            scrollable: find.byType(Scrollable).hitTestable().first,
          );
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> tab(String label) => tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );

      Future<void> back() async {
        await tester.tap(find.byType(BackButton).last);
        await tester.pumpAndSettle();
      }

      // Taps the barrier above a sheet or a dialog.
      Future<void> dismiss() async {
        if (find.byType(ModalBarrier).hitTestable().evaluate().isEmpty) return;
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
      }

      final fixture = PrayerFixture(
        now: DateTime.utc(2026, 10, 9, 10),
        saved: _cairo(),
      );
      await pumpApp(
        tester,
        FakeBackend(
          pages: {
            '2:1': samplePage(
              ids: List.generate(8, (i) => '${100 + i}'),
              totalItems: 8,
            ),
          },
        ),
        locale: config.locale,
        settings: AppSettings(theme: config.theme),
        features: const FeatureFlags(
          prayer: true,
          favorites: true,
          shareCards: true,
        ),
        prayer: fixture.services,
        prayerLog: _markedLog(),
        tasbeeh: _Tasbeeh(),
        adhkar: AssetAdhkarRepository(
          loadString: (path) async => File(path).readAsStringSync(),
        ),
        favorites: _Favorites(),
        imageSharer: _NoSharer(),
      );

      // Home, then the hadiths section.
      await shot('today');
      await tab(l10n.navHadiths);
      await shot('home');
      await tap(find.text(categoriesJson[0]['title']!).first);
      await shot('category');
      await back();
      await tap(find.text(categoriesJson[1]['title']!).first);
      await shot('hadith_list');
      await tap(find.text('حديث 100').first);
      await shot('hadith_details');
      await tap(find.byTooltip(l10n.shareHadith));
      await shot('share_sheet');
      await dismiss();
      await tap(find.byTooltip(l10n.textSize).first);
      await shot('reading_size');
      await dismiss();
      await tab(l10n.navHadiths);
      await tab(l10n.navHadiths);
      await tap(find.byType(SearchEntry));
      await tester.enterText(find.byType(TextField).first, 'صلاة');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      // Let the search's typing pause pass so the results show.
      await tester.pump(const Duration(seconds: 1));
      await shot('search');
      await back();

      // Prayer section.
      await tab(l10n.navPrayer);
      await shot('prayer');
      await tap(find.text(l10n.changeLocation));
      await shot('change_location');
      await back();
      await tap(find.text(l10n.remindersHeading));
      await shot('reminders');
      await back();
      await tap(
        find.text(
          l10n.localeName.startsWith('ar')
              ? 'الهيئة المصرية العامة للمساحة'
              : 'Egyptian General Authority of Survey',
        ),
      );
      await shot('method');
      await back();
      await tap(find.text(l10n.hijriHeading));
      await shot('hijri');
      await back();
      await tap(find.text(l10n.qiblaHeading));
      await shot('qibla');
      await back();

      // More section.
      await tab(l10n.navMore);
      await shot('more');
      await tap(find.text(l10n.favoritesTitle));
      await shot('favorites');
      await back();
      await tap(find.text(l10n.trackerTitle));
      await shot('tracker');
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -900),
      );
      await shot('tracker_month');
      await back();
      await tap(find.text(l10n.tasbeehTitle));
      await shot('tasbeeh');
      await back();
      await tap(find.text(l10n.adhkarTitle));
      await shot('adhkar');
      await tap(find.text(l10n.adhkarMorning).last);
      // Two said, the third (three times) begun.
      for (var i = 0; i < 3; i++) {
        // On the words, above the virtue button.
        await tester.tapAt(
          tester.getTopLeft(find.byType(PageView)) + const Offset(180, 140),
        );
        await tester.pump(AppMotion.emphasis * 2);
        await tester.pumpAndSettle();
      }
      await shot('adhkar_session');
      await back();
      await back();
      await tap(find.text(l10n.settings));
      await shot('settings');
      await tap(find.text(l10n.deleteAllButton));
      await shot('delete_dialog');
      await tap(find.text(l10n.notNow));
      await back();
      await tap(find.text(l10n.aboutTitle));
      await shot('about');
    });
  }

  // Secondary screens, dialogs and sheets (the audit's evidence set).
  // Home through the day: the whole page on a tall screen, at several times in Cairo (UTC+3).
  for (final config in [
    const _Config('ar', ThemePreference.light, size: Size(390, 1900)),
    const _Config('ar', ThemePreference.dark, size: Size(390, 1900)),
    const _Config('en', ThemePreference.light, size: Size(390, 1900)),
    const _Config('ar', ThemePreference.light),
    const _Config(
      'ar',
      ThemePreference.light,
      textScale: 2.0,
      size: Size(390, 2600),
    ),
  ]) {
    testWidgets('today ${config.name}_${config.size.height.round()}', (
      tester,
    ) async {
      tester.view.physicalSize = config.size * 2;
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = config.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final dir =
          'build/screens/$_set/today_${config.name}_${config.size.height.round()}';
      for (final (name, hour, minute) in [
        ('1_fajr', 2, 5),
        ('2_morning', 5, 30),
        ('3_noon', 10, 0),
        ('4_golden', 14, 50),
        ('5_sunset', 15, 25),
        ('6_night', 19, 0),
      ]) {
        final fixture = PrayerFixture(
          now: DateTime.utc(2026, 10, 9, hour, minute),
          saved: _cairo(),
        );
        await pumpApp(
          tester,
          FakeBackend(
            pages: {
              '1:1': samplePage(ids: ['100', '101'], totalItems: 2),
              '2:1': samplePage(ids: ['200', '201'], totalItems: 2),
            },
          ),
          locale: config.locale,
          settings: AppSettings(theme: config.theme),
          features: const FeatureFlags(
            prayer: true,
            quran: true,
            dailyHadith: true,
          ),
          prayer: fixture.services,
          prayerLog: _markedLog(),
          tasbeeh: _Tasbeeh(),
          adhkar: AssetAdhkarRepository(
            loadString: (path) async => File(path).readAsStringSync(),
          ),
          quran: FakeQuranSource(),
          quranUserData: InMemoryQuranUserData()..last = const VerseRef(2, 255),
          dailyHadith: PrefsDailyHadithStore(
            await SharedPreferences.getInstance(),
          ),
        );
        await tester.pumpAndSettle();
        final view = tester.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
    });
  }

  // The first run: the place step, then the reminders step after choosing Cairo.
  for (final config in [
    const _Config('ar', ThemePreference.light),
    const _Config('ar', ThemePreference.dark),
    const _Config('en', ThemePreference.light),
    const _Config('ar', ThemePreference.light, textScale: 2.0),
  ]) {
    testWidgets('first run ${config.name}', (tester) async {
      tester.view.physicalSize = config.size * 2;
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = config.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final l10n = lookupAppLocalizations(Locale(config.locale));
      final dir = 'build/screens/$_set/first_run_${config.name}';
      var index = 0;
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/${++index}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      final fixture = PrayerFixture(
        now: DateTime.utc(2026, 10, 9, 14, 50),
        adhan: FakeAdhanLibrary(),
      );
      await pumpApp(
        tester,
        FakeBackend(),
        locale: config.locale,
        settings: AppSettings(theme: config.theme),
        features: const FeatureFlags(prayer: true, adhanSounds: true),
        prayer: fixture.services,
        firstRun: true,
      );
      await shot('place');
      await tester.tap(find.text(l10n.useMyLocation));
      await shot('reminders');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await shot('reminders_end');
    });
  }

  for (final config in _configs.where(
    (c) => c.textScale == 1.0 && c.label.isEmpty,
  )) {
    testWidgets('secondary ${config.name}', (tester) async {
      tester.view.physicalSize = config.size * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      final l10n = lookupAppLocalizations(Locale(config.locale));
      final dir = 'build/screens/$_set/${config.name}';
      var index = 20;

      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final view = tester.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final number = (++index).toString().padLeft(2, '0');
          File('$dir/${number}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      Future<void> tap(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            200,
            scrollable: find.byType(Scrollable).hitTestable().first,
          );
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> tab(String label) => tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );

      Future<void> back() async {
        await tester.tap(find.byType(BackButton).last);
        await tester.pumpAndSettle();
      }

      Future<void> cancel() async {
        await tester.tap(find.text(l10n.notNow).last);
        await tester.pumpAndSettle();
      }

      final fixture = PrayerFixture(
        now: DateTime.utc(2026, 10, 9, 10),
        saved: _cairo(),
      );
      final log = InMemoryPrayerLog();
      final quranData = InMemoryQuranUserData();
      await pumpApp(
        tester,
        FakeBackend(
          pages: {
            '2:1': samplePage(
              ids: List.generate(8, (i) => '${100 + i}'),
              totalItems: 8,
            ),
          },
        ),
        locale: config.locale,
        settings: AppSettings(theme: config.theme),
        features: const FeatureFlags(
          prayer: true,
          favorites: true,
          shareCards: true,
          quran: true,
        ),
        prayer: fixture.services,
        prayerLog: log,
        tasbeeh: _Tasbeeh(),
        favorites: _Favorites(),
        imageSharer: _NoSharer(),
        quran: _realQuran ? _FileQuranSource() : FakeQuranSource(),
        quranUserData: quranData,
      );

      // Quran.
      await tab(l10n.navQuran);
      await shot('quran');
      await tap(find.text(l10n.quranJump));
      await shot('quran_go_to_dialog');
      await cancel();
      await tap(find.textContaining(RegExp(r'^[١1]\. ')).first);
      await shot('sura_reader');
      if (!_realQuran) {
        await tester.longPress(find.textContaining(placeholderVerse(1, 1)));
        await shot('verse_actions_sheet');
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
      }
      await back();
      if (_realQuran) {
        await tap(find.textContaining(RegExp(r'^[٢2]\. ')).first);
        await shot('sura_reader_baqarah');
        await tester.fling(find.byType(PageView), const Offset(500, 0), 2000);
        await tester.pumpAndSettle();
        await shot('sura_reader_baqarah_next_page');
        await back();
      } else {
        await tap(find.text(l10n.quranSearchHint));
        await tester.enterText(find.byType(TextField).first, 'كلمة');
        await shot('quran_search');
        await back();
        await tap(find.text(l10n.quranBookmarks));
        await shot('quran_bookmarks_empty');
        await back();
      }

      // Prayer secondary screens and dialogs.
      await tab(l10n.navPrayer);
      await tap(find.text(l10n.changeLocation));
      await tap(find.text(l10n.chooseCity));
      await shot('city_picker');
      await back();
      await tap(find.text(l10n.useMyLocation));
      await shot('location_explain_dialog');
      await cancel();
      await back();
      await tap(find.textContaining(RegExp('Egyptian|المصرية')).first);
      await shot('method');
      await back();
      await tap(find.text(l10n.hijriHeading));
      await shot('hijri');
      await back();
      await tap(find.text(l10n.remindersHeading));
      await tap(find.text(l10n.remindersSwitch));
      await shot('reminders_explain_dialog');
      await cancel();
      await back();

      // More: dialogs.
      await tab(l10n.navMore);
      await tap(find.text(l10n.favoritesTitle));
      await tap(find.text(l10n.favoritesClear));
      await shot('favorites_clear_dialog');
      await cancel();
      await back();
      await tap(find.text(l10n.tasbeehTitle));
      await tap(find.text(l10n.tasbeehReset));
      await shot('tasbeeh_reset_dialog');
      await cancel();
      await back();
      await tap(find.text(l10n.trackerTitle));
      await tap(find.text(l10n.trackerDelete));
      await shot('tracker_delete_dialog');
      await cancel();
      await back();

      // Hadith: share as image.
      await tab(l10n.navHadiths);
      await tap(find.text(categoriesJson[1]['title']!));
      await tap(find.text('حديث 100').first);
      await tap(find.byTooltip(l10n.shareHadith));
      await tap(find.text(l10n.shareAsImage));
      await shot('share_card_page');
    });
  }
}
