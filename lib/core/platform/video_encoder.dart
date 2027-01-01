import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The device's own video and audio codecs. Everything happens on the phone: nothing is uploaded.
abstract interface class VideoEncoder {
  /// Turns the recording at [from] into an uncompressed one (WAV, 16 bits, one channel) at [to].
  Future<void> decode({required String from, required String to});

  /// Begins a film of [width] by [height] at [path], with the sound at [audio] when there is one.
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    String? audio,
  });

  /// Adds the next frame, as RGBA bytes from the top. Answers when the next may be sent.
  Future<void> add(Uint8List frame);

  /// Finishes the film.
  Future<void> finish();

  /// Gives up on the film under way, if any, and removes it.
  Future<void> cancel();
}

/// [VideoEncoder] over the `hadeeths/video` channel: `VideoChannel.kt` (MediaCodec) on Android,
/// `VideoChannel.swift` (AVFoundation) on iOS.
class ChannelVideoEncoder implements VideoEncoder {
  const ChannelVideoEncoder([
    this._channel = const MethodChannel('hadeeths/video'),
  ]);

  final MethodChannel _channel;

  /// Android takes the frames here, as they are: packing them for the method channel took longer than
  /// writing them.
  static const _frames = BasicMessageChannel<ByteData?>(
    'hadeeths/video/frames',
    BinaryCodec(),
  );

  @override
  Future<void> decode({required String from, required String to}) =>
      _channel.invokeMethod<void>('decode', {'from': from, 'to': to});

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    String? audio,
  }) => _channel.invokeMethod<void>('start', {
    'path': path,
    'width': width,
    'height': height,
    'fps': fps,
    'audio': audio,
  });

  @override
  Future<void> add(Uint8List frame) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return _channel.invokeMethod<void>('add', frame);
    }
    final reply = await _frames.send(ByteData.sublistView(frame));
    final bytes = reply == null ? null : Uint8List.sublistView(reply);
    if (bytes case [0]) return;
    throw PlatformException(
      code: 'video',
      message: bytes == null ? 'no answer' : utf8.decode(bytes),
    );
  }

  @override
  Future<void> finish() => _channel.invokeMethod<void>('finish');

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
