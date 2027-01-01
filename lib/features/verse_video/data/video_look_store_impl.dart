import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VideoLookStoreImpl implements VideoLookStore {
  const VideoLookStoreImpl(this._prefs);

  final SharedPreferences _prefs;

  static const styleKey = 'verse_video.style';
  static const moodKey = 'verse_video.mood';
  static const frameKey = 'verse_video.frame';
  static const inkKey = 'verse_video.ink';
  static const fontKey = 'verse_video.font';
  static const voiceKey = 'verse_video.voice';

  @override
  VideoLook load() {
    // A value of another type or an unknown name falls back to the default.
    T? named<T extends Enum>(List<T> values, String key) {
      final name = _prefs.get(key);
      return values.where((v) => v.name == name).firstOrNull;
    }

    return const VideoLook().copyWith(
      style: named(VideoStyle.values, styleKey),
      mood: named(VideoMood.values, moodKey),
      frame: named(VideoFrame.values, frameKey),
      ink: named(VideoInk.values, inkKey),
      font: named(VideoFont.values, fontKey),
      voice: _prefs.get(voiceKey) != false,
    );
  }

  @override
  Future<void> save(VideoLook look) async {
    await _prefs.setString(styleKey, look.style.name);
    await _prefs.setString(moodKey, look.mood.name);
    await _prefs.setString(frameKey, look.frame.name);
    await _prefs.setString(inkKey, look.ink.name);
    await _prefs.setString(fontKey, look.font.name);
    await _prefs.setBool(voiceKey, look.voice);
  }

  @override
  Future<void> clear() async {
    for (final key in [
      styleKey,
      moodKey,
      frameKey,
      inkKey,
      fontKey,
      voiceKey,
    ]) {
      await _prefs.remove(key);
    }
  }
}
