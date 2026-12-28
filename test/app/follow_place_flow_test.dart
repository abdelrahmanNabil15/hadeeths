import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/location_service.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/settings/presentation/pages/settings_page.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

final _makkah = GeoPoint(21.42, 39.83);

Future<PrayerFixture> _open(
  WidgetTester tester, {
  bool? follow,
  String locale = 'ar',
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 2600);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  var saved = PrayerPreferences().withLocation(
    PrayerLocation(
      point: GeoPoint(30.04, 31.24),
      source: LocationSource.gps,
      zoneId: PrayerLocation.deviceZoneId,
      countryCode: 'EG',
    ),
  );
  if (follow != null) saved = saved.withFollowPlace(follow: follow);
  final fixture = PrayerFixture(
    saved: saved,
    position: LocationFound(_makkah),
    permissions: {AppPermission.location: PermissionState.granted},
  );
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: const FeatureFlags(prayer: true),
    prayer: fixture.services,
    prayerLog: InMemoryPrayerLog(),
  );
  await tester.pumpAndSettle();
  return fixture;
}

void main() {
  testWidgets('opening the app after a journey updates the times and says so', (
    tester,
  ) async {
    final f = await _open(tester, follow: true);
    expect(f.preferences.stored.location!.point, _makkah);
    expect(find.text('تم تحديث المواقيت حسب موقعك'), findsOneWidget);
    expect(find.text('هل نحدّث المواقيت إذا سافرت؟'), findsNothing);
  });

  testWidgets('coming back to the app reads the place again', (tester) async {
    final f = await _open(tester, follow: true);
    f.location.result = LocationFound(GeoPoint(24.47, 39.61));
    f.clock.advance(const Duration(minutes: 20));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(f.preferences.stored.location!.point, GeoPoint(24.47, 39.61));
  });

  for (final (locale, yes, no) in [
    ('ar', 'حدّثها تلقائيًا', 'لا، شكرًا'),
    ('en', 'Update automatically', 'No, thanks'),
  ]) {
    testWidgets('an earlier user is asked once ($locale, 200%)', (
      tester,
    ) async {
      final f = await _open(tester, locale: locale, textScale: 2);
      expect(f.location.reads, 0);
      await tester.tap(find.text(no));
      await tester.pumpAndSettle();
      expect(find.text(yes), findsNothing);
      expect(f.preferences.stored.followPlace, isFalse);
      expect(f.location.reads, 0);
    });
  }

  testWidgets('saying yes updates at once', (tester) async {
    final f = await _open(tester);
    await tester.tap(find.text('حدّثها تلقائيًا'));
    await tester.pumpAndSettle();
    expect(f.preferences.stored.location!.point, _makkah);
    expect(find.text('حدّثها تلقائيًا'), findsNothing);
  });

  testWidgets('the switch in Settings turns it off', (tester) async {
    final f = await _open(tester, follow: true, locale: 'en');
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.text('Update my location automatically'));
    await tester.pumpAndSettle();
    expect(f.preferences.stored.followPlace, isFalse);
  });
}
