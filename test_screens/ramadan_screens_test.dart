// Renders the Ramadan preparation screens for visual review (not part of the normal test run).
//
//   flutter test test_screens/ramadan_screens_test.dart
//
// Images land in `build/screens/ramadan/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/presentation/pages/bag_page.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/presentation/pages/qada_page.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/imsakiya_page.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/ramadan_hub_page.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_home_entry.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../test/support/prayer_fakes.dart';
import '../test/support/time_support.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

const _screens = ['hub', 'home', 'bag', 'qada', 'imsakiya'];

final _cairo = PrayerPreferences(
  location: PrayerLocation(
    point: GeoPoint(30.06, 31.25),
    source: LocationSource.manual,
    zoneId: 'Africa/Cairo',
    name: 'القاهرة',
    countryCode: 'EG',
  ),
);

/// Keeps the shared imsakiya picture beside the screens.
class _FileSharer implements ImageSharer {
  @override
  Future<void> shareText(String text) async {}

  const _FileSharer(this.name);

  final String name;

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async {
    File('build/screens/ramadan/share_$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(pngs.single);
  }
}

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', ['assets/fonts/Cairo.ttf']);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        'D:/StudioProjects/Flutter/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  for (final (name, locale, dark, scale, started, days) in [
    ('ar_light', 'ar', false, 1.0, true, 48),
    ('ar_dark', 'ar', true, 1.0, true, 48),
    ('en_light', 'en', false, 1.0, false, 7),
    ('ar_light_200', 'ar', false, 2.0, false, 2),
    ('ar_new', 'ar', false, 1.0, false, 48),
    ('ar_dark_new', 'ar', true, 1.0, false, 48),
    ('en_started', 'en', false, 1.0, true, 48),
    ('ar_started_200', 'ar', false, 2.0, true, 48),
  ]) {
    for (final screen in _screens) {
      testWidgets('$screen $name', (tester) async {
        tester.view.physicalSize = screen.contains('hub')
            ? const Size(768, 1800)
            : const Size(768, 2600);
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 56);
        addTearDown(tester.view.reset);
        final database = UserDatabase.inMemory();
        addTearDown(database.close);
        final clock = FakeClock(DateTime.utc(2027, 1, 20, 12));
        final bag = SqliteBagRepository(database.db, clock: clock);
        final qada = SqliteQadaRepository(database.db, clock: clock);
        if (started) {
          await bag.setHabits(BagHabit.values.toSet());
          await qada.setTotal(9);
          for (var i = 1; i < 6; i++) {
            await bag.toggle(DayKey(2027, 1, 20 - i), BagHabit.wird);
          }
          for (final d in [3, 10, 17]) {
            await qada.markFasted(DayKey(2027, 1, d));
          }
        }
        Widget next(BuildContext _) => const SizedBox();
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(locale),
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: DigitScope(
                digits: locale == 'ar'
                    ? Digits.arabicIndicDigits
                    : Digits.western,
                child: child!,
              ),
            ),
            home: switch (screen) {
              'home' => Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    RamadanHomeEntry(
                      clock: clock,
                      bag: bag,
                      qada: qada,
                      facts: (_) async => (
                        daysToRamadan: days,
                        inShaban: true,
                        inRamadan: false,
                      ),
                      hubPage: next,
                      bagPage: next,
                    ),
                  ],
                ),
              ),
              'bag' => BagPage(
                repository: bag,
                clock: clock,
                daysToRamadan: (_) async => days,
              ),
              'qada' => QadaPage(
                repository: qada,
                clock: clock,
                nextRamadanDays: (_) async => days,
              ),
              'imsakiya' => ImsakiyaPage(
                preferences: InMemoryPrayerPreferences(_cairo),
                calculator: const AdhanPrayerTimesCalculator(),
                hijri: const HijriCoreConverter(),
                clock: FakeClock(DateTime.utc(2027, 2, 19, 12)),
                sharer: _FileSharer(name),
              ),
              _ => RamadanHubPage(
                clock: clock,
                bag: bag,
                qada: qada,
                facts: (_) async =>
                    (daysToRamadan: days, inShaban: true, inRamadan: false),
                bagPage: next,
                qadaPage: next,
                imsakiyaPage: next,
              ),
            },
          ),
        );
        await tester.pumpAndSettle();
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/screens/ramadan/${screen}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
          if (screen == 'imsakiya' && scale == 1 && !dark) {
            await tester.tap(find.byType(PremiumBigButton));
            await Future<void>.delayed(const Duration(seconds: 1));
          }
        });
      });
    }
  }
}
