import 'dart:async';

import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/prayer_times/domain/country_lookup.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/location_service.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_service.dart';

/// What changed in the saved preferences.
enum PlaceChange {
  /// The user has travelled: the place, and every time that follows from it, is new.
  moved,

  /// The user answered whether to follow them; the place is the same.
  choice,
}

/// Keeps the saved place right for a user who travels, by reading the position when the app is
/// opened.
///
/// It only does so for a place that came from "Use my location" ([PrayerPreferences.followsPlace]),
/// after the user agreed to it, and while the permission is still granted. It never asks for the
/// permission by itself and never runs in the background. Any failure keeps the place as it was.
class PlaceFollower {
  PlaceFollower({
    required this._preferences,
    required this._permissions,
    required this._location,
    required this._loadCountries,
    required this._reminders,
    required this._clock,
  });

  final PrayerPreferencesRepository _preferences;
  final PermissionFlow _permissions;
  final LocationService _location;
  final Future<CountryLookup> Function() _loadCountries;
  final ReminderService _reminders;
  final Clock _clock;

  /// Nearer than this the times differ by seconds, so the place is left alone.
  static const toleranceMetres = 5000.0;

  /// The position is not read again within this time, however often the app is opened.
  static const rest = Duration(minutes: 15);

  final _changes = StreamController<PlaceChange>.broadcast();
  DateTime? _readAt;
  Future<void>? _running;

  /// Whoever holds a copy of the preferences reads them again on each of these.
  Stream<PlaceChange> get changes => _changes.stream;

  /// Reads the position if it is wanted and due, and moves the place if the user has travelled.
  Future<void> refresh() =>
      _running ??= _refresh().whenComplete(() => _running = null);

  Future<void> _refresh() async {
    try {
      final readAt = _readAt;
      final now = _clock.now();
      if (readAt != null &&
          !now.isBefore(readAt) &&
          now.difference(readAt) < rest) {
        return;
      }
      if (!(await _preferences.load()).followsPlace) return;
      final allowed = await _permissions.ensure(
        AppPermission.location,
        explain: () async => false,
      );
      if (allowed != PermissionOutcome.granted) return;
      final result = await _location.currentPosition();
      // Location switched off costs nothing to find out, so that is looked at again next time.
      if (result is! LocationFailed ||
          result.problem == LocationProblem.timeout) {
        _readAt = now;
      }
      if (result is! LocationFound) return;
      final country = await _countryAt(result.point);

      // Reading takes a while: the user may have chosen a city or changed a setting meanwhile.
      final saved = await _preferences.load();
      final from = saved.location;
      if (from == null || !saved.followsPlace) return;
      if (from.point.distanceTo(result.point) < toleranceMetres) return;
      await _preferences.save(
        saved.withLocation(
          PrayerLocation(
            point: result.point,
            source: LocationSource.gps,
            zoneId: PrayerLocation.deviceZoneId,
            countryCode: country,
          ),
        ),
      );
      _changes.add(PlaceChange.moved);
      unawaited(_reminders.reconcile());
    } on Object {
      // The times stay those of the saved place.
    }
  }

  /// The user's answer. Saying yes needs the permission, which the system may ask for here;
  /// without it nothing is saved and the outcome says why.
  Future<PermissionOutcome> choose({required bool follow}) async {
    if (follow) {
      final allowed = await _permissions.ensure(
        AppPermission.location,
        explain: () async => true,
      );
      if (allowed != PermissionOutcome.granted) return allowed;
    }
    await _preferences.save(
      (await _preferences.load()).withFollowPlace(follow: follow),
    );
    _changes.add(PlaceChange.choice);
    if (follow) {
      _readAt = null;
      unawaited(refresh());
    }
    return PermissionOutcome.granted;
  }

  Future<String?> _countryAt(GeoPoint point) async {
    try {
      return (await _loadCountries()).countryAt(point);
    } on Object {
      return null;
    }
  }
}
