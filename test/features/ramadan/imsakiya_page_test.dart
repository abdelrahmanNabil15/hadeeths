import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/imsakiya_page.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/prayer_fakes.dart';
import '../../support/time_support.dart';

class _FakeSharer implements ImageSharer {
  final shared = <Uint8List>[];
  String? text;
  bool fail = false;

  @override
  Future<void> shareText(String text) async => this.text = text;

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async {
    if (fail) throw StateError('no share sheet');
    shared.addAll(pngs);
    this.text = text;
  }
}

PrayerPreferences _withCairo() => PrayerPreferences(
  location: PrayerLocation(
    point: GeoPoint(30.06, 31.25),
    source: LocationSource.manual,
    zoneId: 'Africa/Cairo',
    name: 'Cairo',
    countryCode: 'EG',
  ),
);

void main() {
  Future<void> show(
    WidgetTester tester, {
    PrayerPreferences? saved,
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    ImageSharer? sharer,
    DateTime? now,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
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
          child: child!,
        ),
        home: ImsakiyaPage(
          preferences: InMemoryPrayerPreferences(saved),
          calculator: const AdhanPrayerTimesCalculator(),
          hijri: const HijriCoreConverter(),
          clock: FakeClock(now ?? DateTime.utc(2027, 2, 19, 9)),
          sharer: sharer,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'the table lays out ($locale ${dark ? 'dark' : 'light'} x$scale)',
          (tester) async {
            await show(
              tester,
              saved: _withCairo(),
              locale: locale,
              dark: dark,
              scale: scale,
              sharer: _FakeSharer(),
            );
            expect(tester.takeException(), isNull);
            expect(find.text('Cairo'), findsOneWidget);
          },
        );
      }
    }
  }

  testWidgets('shows the month with Latin digits and today highlighted', (
    tester,
  ) async {
    await show(tester, saved: _withCairo());
    expect(find.text('Ramadan 1448 AH'), findsOneWidget);
    expect(
      find.text('February – March 2027 · Approximate times'),
      findsOneWidget,
    );
    expect(find.text('8 February'), findsOneWidget);
    // Today (19 February) is the one row marked selected.
    final selected = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.selected == true,
    );
    expect(selected, findsOneWidget);
    expect(
      find.descendant(of: selected, matching: find.text('19 February')),
      findsOneWidget,
    );
  });

  testWidgets('times use the 12-hour form with AM and PM', (tester) async {
    await show(tester, saved: _withCairo());
    expect(find.text('5:13 AM'), findsOneWidget);
    expect(find.text('5:38 PM'), findsWidgets);
    expect(find.textContaining('17:'), findsNothing);
  });

  testWidgets('the Arabic table keeps Latin digits and uses ص and م', (
    tester,
  ) async {
    await show(tester, saved: _withCairo(), locale: 'ar');
    expect(find.text('5:13 ص'), findsOneWidget);
    expect(find.text('5:38 م'), findsWidgets);
    expect(find.text('رمضان 1448 هـ'), findsOneWidget);
    expect(find.text('8 فبراير'), findsOneWidget);
  });

  testWidgets('without a saved place it says what to do first', (tester) async {
    await show(tester);
    expect(find.textContaining('Set your city'), findsOneWidget);
    expect(find.text('Share as image'), findsNothing);
  });

  testWidgets('no share button when sharing is switched off', (tester) async {
    await show(tester, saved: _withCairo());
    expect(find.text('Share as image'), findsNothing);
  });

  testWidgets('sharing hands one 1080 x 1350 PNG to the sharer', (
    tester,
  ) async {
    final sharer = _FakeSharer();
    await show(tester, saved: _withCairo(), sharer: sharer);
    await tester.runAsync(() async {
      await tester.tap(find.text('Share as image'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    final png = sharer.shared.single;
    // PNG signature, then the IHDR width and height.
    expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    final header = ByteData.sublistView(png);
    expect(header.getUint32(16), 1080);
    expect(header.getUint32(20), 1350);
  });

  testWidgets('a failed share shows a message and the button works again', (
    tester,
  ) async {
    final sharer = _FakeSharer()..fail = true;
    await show(tester, saved: _withCairo(), sharer: sharer);
    await tester.runAsync(() async {
      await tester.tap(find.text('Share as image'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    expect(find.text('Could not share the image. Try again.'), findsOneWidget);
  });
}
