import 'package:flutter/services.dart';

/// The compass readings iOS gives over `hadeeths/compass` (`CompassStreamHandler` in
/// `AppDelegate.swift`, iOS only): `[ax, ay, az, mx, my, mz]`, "up" in m/s² then the magnetic
/// field in microtesla, in the phone's axes. The sensors run only while [readings] is listened to.
abstract final class CompassChannel {
  static const channel = EventChannel('hadeeths/compass');

  static Stream<List<double>> readings() =>
      channel.receiveBroadcastStream().map(
        (event) => [
          for (final value in event as List) (value as num).toDouble(),
        ],
      );
}
