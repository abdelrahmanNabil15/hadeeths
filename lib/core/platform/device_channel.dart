import 'package:flutter/services.dart';

/// What large downloads ask of the device.
abstract interface class DeviceStorage {
  /// Whether the connection in use is paid for by the megabyte; null when the device cannot say.
  Future<bool?> metered();

  /// A private folder that the device leaves out of its backups, or null.
  Future<String?> unbackedFolder();
}

/// [DeviceStorage] over the `hadeeths/device` channel (`MainActivity` on Android, `AppDelegate` on
/// iOS). Never throws.
class MethodChannelDeviceStorage implements DeviceStorage {
  const MethodChannelDeviceStorage([
    this._channel = const MethodChannel('hadeeths/device'),
  ]);

  final MethodChannel _channel;

  @override
  Future<bool?> metered() => _ask('metered');

  @override
  Future<String?> unbackedFolder() => _ask('unbackedFolder');

  Future<T?> _ask<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on Object {
      return null;
    }
  }
}
