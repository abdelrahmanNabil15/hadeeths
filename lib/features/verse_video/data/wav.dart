import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// An uncompressed recording of one channel, 16 bits a sample.
class Wav {
  const Wav(this.rate, this.samples);

  final int rate;
  final Int16List samples;

  double get length => samples.length / rate;

  static const _header = 44;

  /// Reads the file the device's decoder wrote. Anything else is refused with a [FormatException].
  factory Wav.parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    String tag(int at) => String.fromCharCodes(bytes, at, at + 4);
    if (bytes.length < _header || tag(0) != 'RIFF' || tag(8) != 'WAVE') {
      throw const FormatException('not a WAV file');
    }
    int? rate;
    var at = 12;
    while (at + 8 <= bytes.length) {
      final size = data.getUint32(at + 4, Endian.little);
      final body = at + 8;
      switch (tag(at)) {
        case 'fmt ':
          if (data.getUint16(body, Endian.little) != 1 ||
              data.getUint16(body + 2, Endian.little) != 1 ||
              data.getUint16(body + 14, Endian.little) != 16) {
            throw const FormatException('not one channel of 16 bits');
          }
          rate = data.getUint32(body + 4, Endian.little);
        case 'data':
          if (rate == null || rate == 0) break;
          final count = math.min(size, bytes.length - body) ~/ 2;
          // Copied, for a sample must begin at an even address.
          final samples = Uint8List(count * 2)
            ..setRange(0, count * 2, bytes, body);
          return Wav(rate, samples.buffer.asInt16List());
      }
      at = body + size + (size & 1);
    }
    throw const FormatException('no sound in the file');
  }

  /// The same sound at [to] samples a second.
  Wav at(int to) {
    if (to == rate || samples.isEmpty) return Wav(to, samples);
    final out = Int16List((samples.length * to / rate).floor());
    for (var i = 0; i < out.length; i++) {
      final x = i * rate / to;
      final a = x.floor();
      final b = math.min(a + 1, samples.length - 1);
      out[i] = (samples[a] + (samples[b] - samples[a]) * (x - a)).round();
    }
    return Wav(to, out);
  }

  /// Loudness from 0 to 1, [perSecond] times a second: quick to rise and slow to fall, as a hand
  /// following the voice would be.
  List<double> loudness(int perSecond) {
    final window = rate / perSecond;
    final raw = <double>[];
    for (var i = 0; (i + 1) * window <= samples.length; i++) {
      final from = (i * window).floor(), to = ((i + 1) * window).floor();
      var sum = 0.0;
      for (var s = from; s < to; s += 4) {
        sum += samples[s] * samples[s];
      }
      raw.add(math.sqrt(sum / ((to - from) / 4)));
    }
    if (raw.isEmpty) return const [];
    final sorted = [...raw]..sort();
    // A floor, so that hiss alone does not count for a voice.
    final loud = math.max(400, sorted[(sorted.length * 0.95).floor()]);
    var held = 0.0;
    return [
      for (final v in raw)
        held +=
            ((v / loud).clamp(0.0, 1.0) - held) * (v / loud > held ? .5 : .16),
    ];
  }

  static Uint8List header(int rate, int samples) {
    final data = ByteData(_header);
    void tag(int at, String name) {
      for (var i = 0; i < 4; i++) {
        data.setUint8(at + i, name.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    data.setUint32(4, 36 + samples * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    data
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, rate, Endian.little)
      ..setUint32(28, rate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little);
    tag(36, 'data');
    data.setUint32(40, samples * 2, Endian.little);
    return data.buffer.asUint8List();
  }

  Uint8List encode() => Uint8List.fromList([
    ...header(rate, samples.length),
    ...samples.buffer.asUint8List(samples.offsetInBytes, samples.length * 2),
  ]);

  /// Joins the recordings at [parts] into [to]: [lead] seconds of silence first, [gap] between
  /// them, [tail] at the end. Returns each one's length, and the loudness of the whole.
  static (List<double>, List<double>) join(
    List<String> parts, {
    required String to,
    required double lead,
    required double gap,
    required double tail,
    required int loudnessRate,
  }) {
    int? rate;
    final lengths = <double>[];
    final whole = BytesBuilder(copy: false);
    void silence(double seconds) =>
        whole.add(Uint8List((seconds * rate!).round() * 2));
    for (final (i, part) in parts.indexed) {
      final read = Wav.parse(File(part).readAsBytesSync());
      rate ??= read.rate;
      final wav = read.at(rate);
      lengths.add(wav.length);
      silence(i == 0 ? lead : gap);
      whole.add(
        wav.samples.buffer.asUint8List(
          wav.samples.offsetInBytes,
          wav.samples.length * 2,
        ),
      );
    }
    if (rate == null) throw const FormatException('nothing to join');
    silence(tail);
    final bytes = whole.takeBytes();
    final file = File(to).openSync(mode: FileMode.write);
    try {
      file
        ..writeFromSync(header(rate, bytes.length ~/ 2))
        ..writeFromSync(bytes);
    } finally {
      file.closeSync();
    }
    return (
      lengths,
      Wav(rate, bytes.buffer.asInt16List()).loudness(loudnessRate),
    );
  }
}
