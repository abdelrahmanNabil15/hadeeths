import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/features/prayer_times/domain/calculation_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/location_service.dart';
import 'package:mynewapp/features/prayer_times/domain/place_follower.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';

import '../../support/prayer_fakes.dart';

final _cairo = GeoPoint(30.04, 31.24);
final _makkah = GeoPoint(21.42, 39.83);

PrayerPreferences _saved({bool? follow = true}) {
  final p = PrayerPreferences().withLocation(
    PrayerLocation(
      point: _cairo,
      source: LocationSource.gps,
      zoneId: PrayerLocation.deviceZoneId,
      countryCode: 'EG',
    ),
  );
  return follow == null ? p : p.withFollowPlace(follow: follow);
}

PrayerFixture _fixture(
  PrayerPreferences saved, {
  LocationResult? position,
  PermissionState permission = PermissionState.granted,
}) => PrayerFixture(
  saved: saved,
  position: position ?? LocationFound(_makkah),
  permissions: {AppPermission.location: permission},
);

/// Reads the position in the middle of which something else happens.
class _SlowLocation extends FakeLocationService {
  _SlowLocation(super.result, this.meanwhile);

  final void Function() meanwhile;

  @override
  Future<LocationResult> currentPosition() async {
    meanwhile();
    return super.currentPosition();
  }
}

void main() {
  test(
    'a user who travelled gets the new place and keeps the method',
    () async {
      final f = _fixture(_saved());
      final changes = <PlaceChange>[];
      f.services.follower.changes.listen(changes.add);
      await f.services.follower.refresh();
      await pumpEventQueue();
      final now = f.preferences.stored;
      expect(now.location!.point, _makkah);
      expect(now.location!.countryCode, 'SA');
      expect(now.location!.usesDeviceZone, isTrue);
      expect(now.settings.method, _saved().settings.method);
      expect(now.followsPlace, isTrue);
      expect(changes, [PlaceChange.moved]);
    },
  );

  test('a few kilometres change nothing', () async {
    final f = _fixture(
      _saved(),
      position: LocationFound(GeoPoint(30.07, 31.24)),
    );
    await f.services.follower.refresh();
    expect(f.location.reads, 1);
    expect(f.preferences.saves, 0);
  });

  group('the position is not read', () {
    test('until the user has agreed, or after a no', () async {
      for (final follow in [null, false]) {
        final f = _fixture(_saved(follow: follow));
        await f.services.follower.refresh();
        expect(f.location.reads, 0);
      }
    });

    test('for a chosen city', () async {
      final city = realCityCatalog().cities.first.toLocation('ar');
      final f = _fixture(_saved().withLocation(city));
      await f.services.follower.refresh();
      expect(f.location.reads, 0);
      expect(f.preferences.stored.location, city);
    });

    test('without the permission, and nothing asks for it', () async {
      final f = _fixture(_saved(), permission: PermissionState.denied);
      await f.services.follower.refresh();
      expect(f.location.reads, 0);
      expect(f.gateway.requested, isEmpty);
    });

    test('again within a quarter of an hour', () async {
      final f = _fixture(_saved());
      await f.services.follower.refresh();
      f.clock.advance(const Duration(minutes: 14));
      await f.services.follower.refresh();
      expect(f.location.reads, 1);
      f.clock.advance(const Duration(minutes: 1));
      await f.services.follower.refresh();
      expect(f.location.reads, 2);
    });
  });

  test(
    'a failed reading keeps the place; switched off is tried again',
    () async {
      final f = _fixture(
        _saved(),
        position: const LocationFailed(LocationProblem.serviceDisabled),
      );
      await f.services.follower.refresh();
      expect(f.preferences.stored.location!.point, _cairo);
      f.location.result = LocationFound(_makkah);
      await f.services.follower.refresh();
      expect(f.preferences.stored.location!.point, _makkah);
    },
  );

  test('what the user changes during the reading is kept', () async {
    late InMemoryPrayerPreferences store;
    void change() {
      store.stored = store.stored.withHijri(HijriSettings(adjustmentDays: 1));
    }

    final f = _fixture(_saved());
    store = f.preferences;
    final follower = PlaceFollower(
      preferences: store,
      permissions: f.services.permissions,
      location: _SlowLocation(LocationFound(_makkah), change),
      loadCountries: f.services.loadCountries,
      reminders: f.services.reminders,
      clock: f.clock,
    );
    await follower.refresh();
    expect(store.stored.location!.point, _makkah);
    expect(store.stored.hijri.adjustmentDays, 1);
  });

  test('a city chosen during the reading wins', () async {
    final city = realCityCatalog().cities.first.toLocation('ar');
    final f = _fixture(_saved());
    final follower = PlaceFollower(
      preferences: f.preferences,
      permissions: f.services.permissions,
      location: _SlowLocation(
        LocationFound(_makkah),
        () => f.preferences.stored = f.preferences.stored.withLocation(city),
      ),
      loadCountries: f.services.loadCountries,
      reminders: f.services.reminders,
      clock: f.clock,
    );
    await follower.refresh();
    expect(f.preferences.stored.location, city);
  });

  test('yes is saved and reads at once; no is saved', () async {
    final f = _fixture(_saved(follow: null));
    expect(
      await f.services.follower.choose(follow: true),
      PermissionOutcome.granted,
    );
    await pumpEventQueue();
    expect(f.preferences.stored.location!.point, _makkah);
    await f.services.follower.choose(follow: false);
    expect(f.preferences.stored.followPlace, isFalse);
  });

  test('yes without the permission is not saved', () async {
    final f = _fixture(
      _saved(follow: null),
      permission: PermissionState.permanentlyDenied,
    );
    expect(
      await f.services.follower.choose(follow: true),
      PermissionOutcome.needsSettings,
    );
    expect(f.preferences.stored.followPlace, isNull);
  });

  test('an open screen takes the new place and does not undo it', () async {
    final f = _fixture(_saved());
    final cubit = PrayerCubit(f.services);
    addTearDown(cubit.close);
    await cubit.load();
    final before = cubit.state.today;
    await f.services.follower.refresh();
    await pumpEventQueue();
    expect(cubit.state.today, isNot(before));
    await cubit.chooseMethod(CalculationMethodId.ummAlQura);
    expect(f.preferences.stored.location!.point, _makkah);
  });

  group('"Use my location"', () {
    test('explained: the place follows from then on', () async {
      final f = _fixture(
        PrayerPreferences(),
        permission: PermissionState.denied,
      );
      final cubit = PrayerCubit(f.services);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.useMyLocation(explain: () async => true);
      expect(f.preferences.stored.followsPlace, isTrue);
    });

    test('allowed before, so not explained: it is asked on Home', () async {
      final f = _fixture(_saved(follow: null));
      final cubit = PrayerCubit(f.services);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.useMyLocation(explain: () async => true);
      expect(f.preferences.stored.asksToFollowPlace, isTrue);
    });
  });
}
