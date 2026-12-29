import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/platform/compass_channel.dart';
import 'package:mynewapp/features/prayer_times/data/ios_compass_source.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  tearDown(() => messenger.setMockStreamHandler(CompassChannel.channel, null));

  test('gravity and the field arrive in order, and cancelling stops', () async {
    var stopped = false;
    messenger.setMockStreamHandler(
      CompassChannel.channel,
      MockStreamHandler.inline(
        onListen: (_, events) => events.success(<double>[1, 2, 3, 4, 5, 6]),
        onCancel: (_) => stopped = true,
      ),
    );
    final sample = await const IosCompassSource().samples().first;
    final up = sample.acceleration, field = sample.magneticField;
    expect([up.x, up.y, up.z], [1, 2, 3]);
    expect([field.x, field.y, field.z], [4, 5, 6]);
    await Future<void>.delayed(Duration.zero);
    expect(stopped, isTrue);
  });

  test('a phone without a compass is an error on the stream', () {
    messenger.setMockStreamHandler(
      CompassChannel.channel,
      MockStreamHandler.inline(
        onListen: (_, events) => events.error(code: 'NO_SENSOR'),
      ),
    );
    expect(
      const IosCompassSource().samples(),
      emitsError(isA<PlatformException>()),
    );
  });

  test('the iPhone side uses the same channel', () {
    expect(
      File('ios/Runner/AppDelegate.swift').readAsStringSync(),
      contains('"${CompassChannel.channel.name}"'),
    );
  });
}
