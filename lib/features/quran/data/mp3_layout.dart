import 'dart:math' as math;
import 'dart:typed_data';

/// Where the sound of an MP3 starts, and how many bytes a second of it takes: enough to ask a
/// server for one part of a long recording. Only for files of one bitrate throughout; in the
/// others a moment cannot be found without reading everything before it.
class Mp3Layout {
  const Mp3Layout._(
    this.start,
    this._header,
    this.bytesPerSecond,
    this._frameTime,
  );

  /// The first byte of sound.
  final int start;
  final int bytesPerSecond;

  /// How long each frame is heard, in milliseconds.
  final double _frameTime;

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
    final version = header >> 11 & 3;
    return Mp3Layout._(
      offset + start,
      header,
      sound.$1 * 125,
      (version == 3 ? 1152 : 576) * 1000 / _samples[version]![header >> 2 & 3],
    );
  }

  /// The first and last byte to ask for, to have the sound between two moments in milliseconds.
  (int, int) range(int from, int to) => (
    start + from * bytesPerSecond ~/ 1000,
    start + to * bytesPerSecond ~/ 1000,
  );

  /// The whole frames in [bytes]; empty when there are none.
  Uint8List whole(Uint8List bytes) {
    final (from, end) = _wholeFrames(bytes);
    return bytes.sublist(from, end);
  }

  /// Where the whole frames in [bytes] begin and end; the same place when there are none.
  (int, int) _wholeFrames(Uint8List bytes) {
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
      return (from, end);
    }
    return (0, 0);
  }

  /// How long the sound comes in before words cut out of a verse, and dies away after them.
  static const _before = 160;
  static const _after = 240;

  /// How much quieter it is at the far ends, in steps of the frames' own loudness (1.5 dB).
  static const _quietest = 24;

  /// A decoder gives the sound of a frame one frame late.
  static const _late = 1;

  double get _frameBytes => bytesPerSecond * _frameTime / 1000;

  int _frameOf(num moment) => math.max(0, moment ~/ _frameTime + _late);

  /// As [range], for [words]: with what comes in before, what dies away after, and the frames that a
  /// decoder must have read before the first one to be heard.
  (int, int) wordsRange(int from, int to) => (
    start + (math.max(0, _frameOf(from - _before) - 4) * _frameBytes).floor(),
    start + ((_frameOf(to + _after) + 2) * _frameBytes).ceil(),
  );

  /// The frames in [bytes], which begin at [offset] in the file, for the words between two moments.
  /// The words are as recorded; what is around them comes in and dies away softly, so that they
  /// neither lose their edges nor are cut off in a voice that goes on.
  Uint8List words(Uint8List bytes, int offset, int from, int to) {
    final (lead, end) = _wholeFrames(bytes);
    final frames = bytes.sublist(lead, end);
    if (frames.isEmpty) return frames;
    final number = ((offset + lead - start) / _frameBytes).round();
    final starts = <int>[];
    for (var at = 0; at < frames.length; at += _frame(frames, at)!.$2) {
      starts.add(at);
    }
    final heard = (_frameOf(from - _before) - number).clamp(
      0,
      starts.length - 1,
    );
    final last = (_frameOf(to + _after) - number).clamp(
      heard,
      starts.length - 1,
    );
    // A frame may begin in the ones before it.
    var first = heard;
    var missing = _reaches(frames, starts[heard]);
    while (missing > 0 && first > 0) {
      first--;
      missing -=
          starts[first + 1] -
          starts[first] -
          _headLength(frames, starts[first]);
    }
    for (var i = first; i <= last; i++) {
      if (i < heard) {
        _soften(frames, starts[i], 255);
        continue;
      }
      final time = (number + i - _late) * _frameTime;
      final away = math.max(
        (from - time - _frameTime) / _before,
        (time - to) / _after,
      );
      if (away > 0) {
        _soften(frames, starts[i], (math.min(1, away) * _quietest).round());
      }
    }
    return frames.sublist(
      starts[first],
      last + 1 < starts.length ? starts[last + 1] : frames.length,
    );
  }

  static bool _isFirstVersion(Uint8List bytes, int at) =>
      bytes[at + 1] >> 3 & 3 == 3;

  static bool _isMono(Uint8List bytes, int at) => bytes[at + 3] >> 6 == 3;

  /// Where what a frame says of its sound begins: after the header, and its checksum if it has one.
  static int _sideAt(Uint8List bytes, int at) =>
      at + (bytes[at + 1] & 1 == 1 ? 4 : 6);

  /// The bytes of a frame that are not sound.
  static int _headLength(Uint8List bytes, int at) =>
      _sideAt(bytes, at) -
      at +
      switch ((_isFirstVersion(bytes, at), _isMono(bytes, at))) {
        (true, true) || (false, false) => 17,
        (true, false) => 32,
        (false, true) => 9,
      };

  /// How many bytes of the frames before it a frame begins in.
  static int _reaches(Uint8List bytes, int at) {
    final side = _sideAt(bytes, at);
    return _isFirstVersion(bytes, at)
        ? bytes[side] << 1 | bytes[side + 1] >> 7
        : bytes[side];
  }

  /// Turns a frame down by [steps] of 1.5 dB, by the loudness written in it (`global_gain`).
  static void _soften(Uint8List bytes, int at, int steps) {
    final side = _sideAt(bytes, at) * 8;
    final mono = _isMono(bytes, at);
    final (first, length, count) = _isFirstVersion(bytes, at)
        ? (mono ? 18 : 20, 59, mono ? 2 : 4)
        : (mono ? 9 : 10, 63, mono ? 1 : 2);
    for (var i = 0; i < count; i++) {
      final gain = side + first + i * length + 21;
      final shift = 8 - gain % 8;
      final byte = gain ~/ 8;
      final both = bytes[byte] << 8 | bytes[byte + 1];
      final quieter = math.max(0, (both >> shift & 255) - steps);
      final now = both & ~(255 << shift) | quieter << shift;
      bytes[byte] = now >> 8;
      bytes[byte + 1] = now & 255;
    }
  }
}
