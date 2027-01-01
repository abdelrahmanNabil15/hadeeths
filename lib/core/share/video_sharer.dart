import 'dart:io';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a finished film over: to the system share sheet, or to the phone's own photos.
abstract interface class VideoSharer {
  Future<void> shareVideo(String path, {required String text});

  /// Whether [saveVideo] works on this phone: from Android 10, and on iOS.
  Future<bool> canSave();

  /// Adds the film to the photos. Throws when it could not, or was not allowed to.
  Future<void> saveVideo(String path);
}

/// Saves over the `hadeeths/video` channel (`FilmGallery`, on both platforms).
class SystemVideoSharer implements VideoSharer {
  const SystemVideoSharer([
    this._channel = const MethodChannel('hadeeths/video'),
  ]);

  final MethodChannel _channel;

  @override
  Future<void> shareVideo(String path, {required String text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'video/mp4')],
        text: text,
      ),
    );
  }

  @override
  Future<bool> canSave() async =>
      Platform.isIOS || (await _channel.invokeMethod<bool>('canSave') ?? false);

  @override
  Future<void> saveVideo(String path) =>
      _channel.invokeMethod<void>('save', {'path': path});
}
