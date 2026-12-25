import 'dart:typed_data';

/// Where the sound of an MP3 starts, and how many bytes a second of it takes: enough to ask a
/// server for one part of a long recording. Only for files of one bitrate throughout; in the
/// others a moment cannot be found without reading everything before it.
class Mp3Layout {
  const Mp3Layout._(this.start, this._header, this.bytesPerSecond);

  /// The first byte of sound.
  final int start;
  final int bytesPerSecond;

  /// What every frame's header says in its second and third bytes, but for its padding.
  final int _header;

  static const _rates1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const _rates2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
  static const _samples = {
    3: [44100, 48000, 32000],
    2: [22050, 24000, 16000],
    0: [11025, 12000, 8000],
  };

  /// How long the tag before the sound is; 0 without one.
  static int tagLength(Uint8List head) =>
      head.length < 10 || head[0] != 0x49 || head[1] != 0x44 || head[2] != 0x33
      ? 0
      : 10 +
            ((head[6] & 127) << 21 |
                (head[7] & 127) << 14 |
                (head[8] & 127) << 7 |
                head[9] & 127);

  /// The kilobits a second and the length of the layer III frame at [at]; null if none is there.
  static (int, int)? _frame(Uint8List bytes, int at) {
    if (at + 4 > bytes.length ||
        bytes[at] != 0xFF ||
        bytes[at + 1] & 0xE6 != 0xE2) {
      return null;
    }
    final version = bytes[at + 1] >> 3 & 3;
    final rate = bytes[at + 2] >> 4;
    final sample = bytes[at + 2] >> 2 & 3;
    if (version == 1 || rate == 0 || rate == 15 || sample == 3) return null;
    final kilobits = (version == 3 ? _rates1 : _rates2)[rate];
    final length =
        (version == 3 ? 144 : 72) *
            kilobits *
            1000 ~/
            _samples[version]![sample] +
        (bytes[at + 2] >> 1 & 1);
    return (kilobits, length);
  }

  static int _headerAt(Uint8List bytes, int at) =>
      bytes[at + 1] << 8 | bytes[at + 2] & 0xFD;

  /// Reads [bytes], which begin at [offset] in the file and where the sound does; null when it is
  /// not an MP3 of one bitrate.
  static Mp3Layout? read(Uint8List bytes, {required int offset}) {
    var at = 0;
    final first = _frame(bytes, at);
    if (first == null) return null;
    final info = String.fromCharCodes(
      bytes.sublist(0, first.$2.clamp(0, bytes.length)),
    );
    if (info.contains('Xing') || info.contains('VBRI')) return null;
    // A frame about the file, with no sound in it.
    if (info.contains('Info')) at = first.$2;
    final start = at;
    final sound = _frame(bytes, at);
    if (sound == null) return null;
    final header = _headerAt(bytes, at);
    for (var i = 0; i < 8; i++) {
      final frame = _frame(bytes, at);
      if (frame == null || _headerAt(bytes, at) != header) return null;
      at += frame.$2;
    }
    return Mp3Layout._(offset + start, header, sound.$1 * 125);
  }

  /// The first and last byte to ask for, to have the sound between two moments in milliseconds.
  (int, int) range(int from, int to) => (
    start + from * bytesPerSecond ~/ 1000,
    start + to * bytesPerSecond ~/ 1000,
  );

  /// The whole frames in [bytes]; empty when there are none.
  Uint8List whole(Uint8List bytes) {
    bool isFrame(int at) =>
        _frame(bytes, at) != null && _headerAt(bytes, at) == _header;
    for (var from = 0; from + 4 <= bytes.length; from++) {
      if (!isFrame(from) || !isFrame(from + _frame(bytes, from)!.$2)) continue;
      var end = from;
      while (isFrame(end)) {
        final next = end + _frame(bytes, end)!.$2;
        if (next > bytes.length) break;
        end = next;
      }
      return bytes.sublist(from, end);
    }
    return Uint8List(0);
  }
}
