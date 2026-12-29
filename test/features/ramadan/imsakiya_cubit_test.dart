import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/ramadan/presentation/state/imsakiya_cubit.dart';

import '../../support/prayer_fakes.dart';
import '../../support/time_support.dart';

PrayerLocation _cairo() => PrayerLocation(
  point: GeoPoint(30.06, 31.25),
  source: LocationSource.manual,
  zoneId: 'Africa/Cairo',
  name: 'Cairo',
  countryCode: 'EG',
);

ImsakiyaCubit _cubit(InMemoryPrayerPreferences preferences, DateTime now) =>
    ImsakiyaCubit(
      preferences: preferences,
      calculator: const AdhanPrayerTimesCalculator(),
      hijri: const HijriCoreConverter(),
      clock: FakeClock(now),
    );

void main() {
  test('needs a place first', () async {
    final cubit = _cubit(
      InMemoryPrayerPreferences(),
      DateTime.utc(2027, 2, 19),
    );
    await cubit.load();
    expect(cubit.state.status, ImsakiyaStatus.needsPlace);
    await cubit.close();
  });

  test('inside Ramadan the table is ready and today is found', () async {
    final preferences = InMemoryPrayerPreferences(
      PrayerPreferences(location: _cairo()),
    );
    final cubit = _cubit(preferences, DateTime.utc(2027, 2, 19, 9));
    await cubit.load();
    expect(cubit.state.status, ImsakiyaStatus.ready);
    expect(cubit.state.placeName, 'Cairo');
    expect(cubit.state.imsakiya!.season.hijriYear, 1448);
    expect(cubit.state.imsakiya!.rowFor(cubit.state.today!)!.ramadanDay, 12);
    await cubit.close();
  });

  test(
    'before Ramadan the next one is shown and no row is highlighted',
    () async {
      final preferences = InMemoryPrayerPreferences(
        PrayerPreferences(location: _cairo()),
      );
      final cubit = _cubit(preferences, DateTime.utc(2026, 12, 21, 9));
      await cubit.load();
      expect(cubit.state.status, ImsakiyaStatus.ready);
      expect(cubit.state.imsakiya!.season.hijriYear, 1448);
      expect(cubit.state.imsakiya!.rowFor(cubit.state.today!), isNull);
      await cubit.close();
    },
  );

  test(
    'a late-evening UTC clock uses the place date, not the UTC one',
    () async {
      final preferences = InMemoryPrayerPreferences(
        PrayerPreferences(location: _cairo()),
      );
      // 22:30 UTC on 7 February is already 8 February in Cairo (UTC+2).
      final cubit = _cubit(preferences, DateTime.utc(2027, 2, 7, 22, 30));
      await cubit.load();
      expect(cubit.state.today, DateTime.utc(2027, 2, 8));
      expect(cubit.state.imsakiya!.rowFor(cubit.state.today!)!.ramadanDay, 1);
      await cubit.close();
    },
  );

  test('an unreadable saved place is unavailable, not a crash', () async {
    final preferences = _Broken();
    final cubit = ImsakiyaCubit(
      preferences: preferences,
      calculator: const AdhanPrayerTimesCalculator(),
      hijri: const HijriCoreConverter(),
      clock: FakeClock(DateTime.utc(2027, 2, 19)),
    );
    await cubit.load();
    expect(cubit.state.status, ImsakiyaStatus.unavailable);
    await cubit.close();
  });
}

class _Broken extends InMemoryPrayerPreferences {
  @override
  Future<PrayerPreferences> load() async => throw StateError('corrupt');
}
