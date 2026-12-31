import 'package:share_plus/share_plus.dart';

/// Hands a film to the system share sheet, from which it can also be saved to the photos.
abstract interface class VideoSharer {
  Future<void> shareVideo(String path, {required String text});
}

class SystemVideoSharer implements VideoSharer {
  const SystemVideoSharer();

  @override
  Future<void> shareVideo(String path, {required String text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'video/mp4')],
        text: text,
      ),
    );
  }
}
