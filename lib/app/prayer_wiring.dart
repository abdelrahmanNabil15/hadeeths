import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:dio/dio.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/app/composite_permission_gateway.dart';
import 'package:mynewapp/app/full_adhan_coordinator.dart';
import 'package:mynewapp/app/reminder_coordinator.dart';
import 'package:mynewapp/app/widget_snapshot.dart';
import 'package:mynewapp/app/widget_updating_reminders.dart';
import 'package:mynewapp/core/notifications/local_notifications_gateway.dart';
import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/platform/adhan_sound_bridge.dart';
import 'package:mynewapp/core/platform/full_adhan_channel.dart';
import 'package:mynewapp/core/platform/home_widget_bridge.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/adhan_sounds/data/file_adhan_library.dart';
import 'package:mynewapp/features/adhan_sounds/data/just_audio_adhan_player.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/geolocator_location_service.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/data/ios_compass_source.dart';
import 'package:mynewapp/features/prayer_times/data/prayer_preferences_repository_impl.dart';
import 'package:mynewapp/features/prayer_times/data/sensors_plus_compass_source.dart';
import 'package:mynewapp/features/prayer_times/domain/city.dart';
import 'package:mynewapp/features/prayer_times/domain/country_lookup.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/domain/world_magnetic_model.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds the real prayer services. The city list and the country borders are read from the
/// app's assets the first time they are needed, then kept.
PrayerServices buildPrayerServices({
  required SharedPreferences preferences,
  required Future<AppSettings> Function() loadAppSettings,
  HomeWidgetBridge? homeWidget,
  bool adhanSounds = false,
  bool ramadanMode = false,
  Future<bool> Function()? qadaReminderWanted,
}) {
  Future<Map<String, dynamic>> asset(String path) async =>
      jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;
  Future<CityCatalog>? cities;
  Future<CountryLookup>? countries;
  Future<WorldMagneticModel>? magnetic;
  // Downloadable adhan recordings, only when the feature is on. Usable as the reminder's sound
  // on Android 10 and later; elsewhere (iOS), played only in the app.
  final adhan = adhanSounds
      ? FileAdhanLibrary(
          directory: () async {
            final base = await getApplicationSupportDirectory();
            return Directory('${base.path}${Platform.pathSeparator}adhan');
          },
          dio: Dio(),
          bridge: MethodChannelAdhanSoundBridge(),
          // iOS keeps its short notification-sound clips here (`Library/Sounds`); irrelevant on
          // Android, which lists the full recording itself instead (see docs/ADHAN_SOUNDS.md).
          iosSoundsDirectory: Platform.isIOS
              ? () async {
                  final base = await getLibraryDirectory();
                  return Directory(
                    '${base.path}${Platform.pathSeparator}Sounds',
                  );
                }
              : null,
        )
      : null;
  final notifications = LocalNotificationsGateway(soundResolver: adhan);
  final prayerPreferences = PrayerPreferencesRepositoryImpl(preferences);
  // Plays the full adhan in the app when iOS asks for it (foreground delivery of a "Full adhan"
  // reminder, or a tap on it). Android never asks: its notification already plays the full file.
  if (adhan != null && Platform.isIOS) {
    FullAdhanCoordinator(
      channel: MethodChannelFullAdhanChannel(),
      library: adhan,
      player: JustAudioAdhanPlayer(),
      volume: () async =>
          (await prayerPreferences.load()).reminders.adhanVolume,
    );
  }
  const calculator = AdhanPrayerTimesCalculator();
  final coordinator = ReminderCoordinator(
    preferences: prayerPreferences,
    calculator: calculator,
    gateway: notifications,
    loadAppSettings: loadAppSettings,
    qadaWanted: qadaReminderWanted,
    ramadanHijri: ramadanMode ? const HijriCoreConverter() : null,
  );
  return PrayerServices(
    preferences: prayerPreferences,
    calculator: calculator,
    reminders: homeWidget == null
        ? coordinator
        : WidgetUpdatingReminderService(
            inner: coordinator,
            bridge: homeWidget,
            snapshot: () async {
              final app = await loadAppSettings();
              final env = ReminderEnvironment.current();
              final language = ReminderCoordinator.languageFor(app, env);
              final saved = await prayerPreferences.load();
              return buildWidgetSnapshot(
                preferences: saved,
                calculator: calculator,
                l10n: lookupAppLocalizations(Locale(language)),
                digits: ReminderCoordinator.digitsFor(app, language),
                use24Hour: env.use24Hour,
                now: const SystemClock().now(),
                calendar: RamadanCalendar(
                  converter: const HijriCoreConverter(),
                  settings: saved.hijri,
                ),
                ramadan: ramadanMode,
              );
            },
          ),
    ramadanReminders: ramadanMode,
    adhan: adhan,
    adhanPlayer: adhan == null ? null : () => JustAudioAdhanPlayer(),
    hijri: const HijriCoreConverter(),
    permissions: PermissionFlow(
      buildPermissionGateway(notifications: notifications),
    ),
    location: const GeolocatorLocationService(),
    loadCities: () =>
        cities ??= asset('assets/data/cities.json').then(CityCatalog.fromJson),
    loadCountries: () => countries ??= asset(
      'assets/data/countries_110m.json',
    ).then(CountryLookup.fromJson),
    compass: defaultTargetPlatform == TargetPlatform.iOS
        ? const IosCompassSource()
        : const SensorsPlusCompassSource(),
    loadMagneticModel: () => magnetic ??= rootBundle
        .loadString('assets/data/wmm2025.cof')
        .then(WorldMagneticModel.parse),
  );
}

/// Sends each permission to the plugin that can ask for it, and opens the app's page in the system
/// settings. Every [AppPermission] must have a route: one without it would silently report
/// "unavailable" (a test checks this).
CompositePermissionGateway buildPermissionGateway({
  required LocalNotificationsGateway notifications,
}) {
  const location = GeolocatorPermissionGateway();
  final notificationPermissions = NotificationPermissionGateway(notifications);
  return CompositePermissionGateway(
    byPermission: {
      AppPermission.location: location,
      AppPermission.notifications: notificationPermissions,
      AppPermission.exactAlarms: notificationPermissions,
    },
    settingsOpener: location,
  );
}
