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
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/ramadan_hub_page.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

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
  ]) {
    testWidgets('hub $name', (tester) async {
      tester.view.physicalSize = const Size(768, 1800);
      tester.view.devicePixelRatio = 2;
      tester.view.padding = const FakeViewPadding(top: 56);
      addTearDown(tester.view.reset);
      final database = UserDatabase.inMemory();
      addTearDown(database.close);
      final clock = FakeClock(DateTime.utc(2027, 1, 20, 12));
      final bag = SqliteBagRepository(database.db, clock: clock);
      final qada = SqliteQadaRepository(database.db, clock: clock);
      if (started) {
        await bag.setHabits({BagHabit.wird});
        await qada.setTotal(9);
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
          home: RamadanHubPage(
            clock: clock,
            bag: bag,
            qada: qada,
            facts: (_) async => (daysToRamadan: days, inShaban: true),
            bagPage: next,
            qadaPage: next,
            imsakiyaPage: next,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      await tester.runAsync(() async {
        final image = await layer.toImage(
          Offset.zero & tester.view.physicalSize,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/screens/ramadan/hub_$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
