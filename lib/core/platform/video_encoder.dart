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
  Future<void> add(Uint8List frame) =>
      _channel.invokeMethod<void>('add', frame);

  @override
  Future<void> finish() => _channel.invokeMethod<void>('finish');

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
