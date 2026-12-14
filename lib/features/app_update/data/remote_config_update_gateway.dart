import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:mynewapp/features/app_update/domain/update_gateway.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// [UpdateGateway] over Firebase Remote Config. The owner sets, in the Firebase console, the integer
/// parameters [androidKey] and [iosKey]: the lowest build number (the number after the `+` in the
/// version) that may still run. Both default to 0 (no minimum) inside the app.
class RemoteConfigUpdateGateway implements UpdateGateway {
  RemoteConfigUpdateGateway({
    this.config,
    Future<int?> Function()? installedBuild,
    String? key,
    this.timeout = const Duration(seconds: 5),
  }) : _installedBuild = installedBuild ?? _packageBuild,
       _key = key ?? _platformKey();

  static const androidKey = 'min_build_android';
  static const iosKey = 'min_build_ios';

  /// Supplied by tests; the app uses the shared instance.
  final FirebaseRemoteConfig? config;
  final Future<int?> Function() _installedBuild;
  final String? _key;
  final Duration timeout;

  static String? _platformKey() => Platform.isAndroid
      ? androidKey
      : Platform.isIOS
      ? iosKey
      : null;

  static Future<int?> _packageBuild() async =>
      int.tryParse((await PackageInfo.fromPlatform()).buildNumber);

  @override
  Future<bool> updateRequired() async {
    try {
      if (Firebase.apps.isEmpty && config == null) return false;
      final key = _key;
      if (key == null) return false;
      final remote = config ?? FirebaseRemoteConfig.instance;
      await remote.setDefaults({key: 0});
      await remote.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: timeout,
          // A change in the console reaches a phone within an hour. The server also limits how
          // often one app may fetch, so this is not lowered.
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      try {
        await remote.fetchAndActivate().timeout(timeout);
      } on Object {
        // Offline or throttled: the values fetched earlier (or the default) are used.
      }
      final installed = await _installedBuild();
      if (installed == null) return false;
      return buildTooOld(installed: installed, minimum: remote.getInt(key));
    } on Object {
      return false;
    }
  }
}
