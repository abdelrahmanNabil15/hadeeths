import 'dart:typed_data';

/// Makes an MP3 quieter and gives it a soft start, without decoding or re-encoding it.
///
/// Every MP3 Layer III frame stores a "global gain" per granule and channel in its side information:
/// each step of it is 1.5 dB. Lowering it lowers the volume exactly, loses nothing, and is how
/// "MP3Gain" works. A rise over the first frames gives a fade-in. Downloaded adhan recordings are
/// often mastered very loud; played at full volume from a notification they startle people.
///
/// The bytes come back unchanged if the data does not look like a plain Layer III stream.
Uint8List softenMp3(
  Uint8List input, {
  int reduceSteps = 6,
  Duration fadeIn = const Duration(milliseconds: 2500),
  int fadeSteps = 30,
}) {
  final data = Uint8List.fromList(input);
  var position = _afterId3(data);
  var frameIndex = 0;
  var changed = 0;
  final fadeFrames = _fadeFrames(data, position, fadeIn);
  while (position + 4 <= data.length) {
    final frame = _Frame.parse(data, position);
    if (frame == null || position + frame.length > data.length) {
      position++;
      continue;
    }
    final extra = frameIndex < fadeFrames
        ? (fadeSteps * (1 - frameIndex / fadeFrames)).round()
        : 0;
    if (frame.softened(data, position, reduceSteps + extra)) changed++;
    position += frame.length;
    frameIndex++;
  }
  return changed == 0 ? input : data;
}

int _afterId3(Uint8List d) {
  if (d.length > 10 && d[0] == 0x49 && d[1] == 0x44 && d[2] == 0x33) {
    final size =
        (d[6] & 0x7F) << 21 |
        (d[7] & 0x7F) << 14 |
        (d[8] & 0x7F) << 7 |
        (d[9] & 0x7F);
    return 10 + size;
  }
  return 0;
}

/// How many frames make [fadeIn], read from the first frame's sample rate.
int _fadeFrames(Uint8List d, int start, Duration fadeIn) {
  for (var p = start; p + 4 <= d.length && p < start + 8192; p++) {
    final frame = _Frame.parse(d, p);
    if (frame != null) {
      return (fadeIn.inMicroseconds * frame.sampleRate) ~/
          (frame.samplesPerFrame * 1000000);
    }
  }
  return 0;
}

class _Frame {
  _Frame({
    required this.length,
    required this.sampleRate,
    required this.samplesPerFrame,
    required this.mpeg1,
    required this.channels,
    required this.protectedByCrc,
  });

  static const _bitrates1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const _bitrates2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
  static const _rates = {
    3: [44100, 48000, 32000],
    2: [22050, 24000, 16000],
    0: [11025, 12000, 8000],
  };

  final int length;
  final int sampleRate;
  final int samplesPerFrame;
  final bool mpeg1;
  final int channels;
  final bool protectedByCrc;

  /// The frame starting at [p], or null if the bytes there are not a Layer III frame header.
  static _Frame? parse(Uint8List d, int p) {
    if (d[p] != 0xFF || (d[p + 1] & 0xE0) != 0xE0) return null;
    final version = (d[p + 1] >> 3) & 3;
    final layer = (d[p + 1] >> 1) & 3;
    if (version == 1 || layer != 1) return null;
    final bitrateIndex = d[p + 2] >> 4;
    final rateIndex = (d[p + 2] >> 2) & 3;
    if (bitrateIndex == 0 || bitrateIndex == 15 || rateIndex == 3) return null;
    final mpeg1 = version == 3;
    final rate = _rates[version]![rateIndex];
    final bitrate = (mpeg1 ? _bitrates1 : _bitrates2)[bitrateIndex] * 1000;
    final padding = (d[p + 2] >> 1) & 1;
    final length = (mpeg1 ? 144 : 72) * bitrate ~/ rate + padding;
    return _Frame(
      length: length,
      sampleRate: rate,
      samplesPerFrame: mpeg1 ? 1152 : 576,
      mpeg1: mpeg1,
      channels: (d[p + 3] >> 6) == 3 ? 1 : 2,
      protectedByCrc: (d[p + 1] & 1) == 0,
    );
  }

  /// Lowers every granule's global gain in the frame at [p] by [steps]. True if it changed.
  bool softened(Uint8List d, int p, int steps) {
    final sideStart = p + 4 + (protectedByCrc ? 2 : 0);
    final sideSize = mpeg1
        ? (channels == 1 ? 17 : 32)
        : (channels == 1 ? 9 : 17);
    if (sideStart + sideSize > p + length) return false;
    // A Xing / Info header frame carries no sound.
    final tag = String.fromCharCodes(
      d.sublist(
        sideStart + sideSize,
        (sideStart + sideSize + 4).clamp(0, d.length),
      ),
    );
    if (tag == 'Xing' || tag == 'Info') return false;

    if (protectedByCrc) {
      final stored = d[p + 4] << 8 | d[p + 5];
      if (_crc(d, p, sideStart, sideSize) != stored) return false;
    }
    final granules = mpeg1 ? 2 : 1;
    final perGranule = mpeg1 ? 59 : 63;
    final base = mpeg1
        ? 9 + (channels == 1 ? 5 : 3) + 4 * channels
        : 8 + (channels == 1 ? 1 : 2);
    var any = false;
    for (var k = 0; k < granules * channels; k++) {
      final bit = base + k * perGranule + 21;
      final gain = _read8(d, sideStart, bit);
      final lowered = (gain - steps).clamp(0, 255);
      if (lowered != gain) {
        _write8(d, sideStart, bit, lowered);
        any = true;
      }
    }
    if (any && protectedByCrc) {
      final crc = _crc(d, p, sideStart, sideSize);
      d[p + 4] = crc >> 8;
      d[p + 5] = crc & 0xFF;
    }
    return any;
  }

  static int _read8(Uint8List d, int start, int bit) {
    var value = 0;
    for (var i = 0; i < 8; i++) {
      final b = bit + i;
      value = value << 1 | (d[start + (b >> 3)] >> (7 - (b & 7))) & 1;
    }
    return value;
  }

  static void _write8(Uint8List d, int start, int bit, int value) {
    for (var i = 0; i < 8; i++) {
      final b = bit + i;
      final index = start + (b >> 3);
      final mask = 1 << (7 - (b & 7));
      if ((value >> (7 - i)) & 1 == 1) {
        d[index] |= mask;
      } else {
        d[index] &= ~mask;
      }
    }
  }

  /// The frame's CRC-16 (polynomial 0x8005, start 0xFFFF): the last two header bytes, then the
  /// side information.
  static int _crc(Uint8List d, int p, int sideStart, int sideSize) {
    var crc = 0xFFFF;
    void feed(int byte) {
      for (var i = 7; i >= 0; i--) {
        final bit = (byte >> i) & 1;
        final top = (crc >> 15) & 1;
        crc = (crc << 1) & 0xFFFF;
        if (top != bit) crc ^= 0x8005;
      }
    }

    feed(d[p + 2]);
    feed(d[p + 3]);
    for (var i = 0; i < sideSize; i++) {
      feed(d[sideStart + i]);
    }
    return crc;
  }
}
