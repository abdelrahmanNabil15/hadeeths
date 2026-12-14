import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/adhan_sounds/data/mp3_softener.dart';

/// One MPEG-1 Layer III stereo frame at 128 kbit/s, 44.1 kHz (417 bytes), no CRC, with
/// [gain] as the global gain of all four granules.
Uint8List _frame(int gain) {
  final f = Uint8List(417);
  f[0] = 0xFF;
  f[1] = 0xFB;
  f[2] = 0x90;
  f[3] = 0x00;
  // Side information starts at byte 4: 9 + 3 + 8 bits, then 59 bits per granule and channel;
  // global gain sits 21 bits into each.
  for (var k = 0; k < 4; k++) {
    final bit = 20 + k * 59 + 21;
    for (var i = 0; i < 8; i++) {
      if ((gain >> (7 - i)) & 1 == 1) {
        final b = bit + i;
        f[4 + (b >> 3)] |= 1 << (7 - (b & 7));
      }
    }
  }
  return f;
}

int _gain(Uint8List d, int frame, int granule) {
  final bit = 20 + granule * 59 + 21;
  var v = 0;
  for (var i = 0; i < 8; i++) {
    final b = bit + i;
    v = v << 1 | (d[frame * 417 + 4 + (b >> 3)] >> (7 - (b & 7))) & 1;
  }
  return v;
}

void main() {
  test('lowers the global gain by the steps, after the fade-in', () {
    final frames = [for (var i = 0; i < 200; i++) _frame(150)];
    final input = Uint8List.fromList([for (final f in frames) ...f]);
    final out = softenMp3(input, reduceSteps: 6);
    expect(out.length, input.length);
    expect(_gain(out, 199, 0), 144);
    expect(_gain(out, 199, 3), 144);
    expect(_gain(out, 0, 0), lessThan(144 - 20));
    expect(_gain(out, 40, 0), lessThanOrEqualTo(144));
  });

  test('never goes below zero', () {
    final out = softenMp3(
      Uint8List.fromList([for (var i = 0; i < 200; i++) ..._frame(3)]),
    );
    expect(_gain(out, 100, 0), 0);
  });

  test('bytes that are not an MP3 come back unchanged', () {
    final junk = Uint8List.fromList(List.generate(2000, (i) => i % 200));
    expect(softenMp3(junk), junk);
    expect(identical(softenMp3(junk), junk), isTrue);
  });
}
