import 'dart:io';
import 'dart:isolate';

import 'package:mynewapp/core/platform/video_encoder.dart';
import 'package:mynewapp/core/result/result.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:mynewapp/features/verse_video/data/wav.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';

/// Takes each verse from what is kept on the phone, or fetches it for this one use, has the device
/// decode it, and joins them.
class VerseVoiceSourceImpl implements VerseVoiceSource {
  VerseVoiceSourceImpl({
    required this.repository,
    required this.library,
    required this.timings,
    required this.encoder,
    required this.folder,
  });

  final QuranContentRepository repository;
  final RecitationLibrary library;
  final WordTimings timings;
  final VideoEncoder encoder;

  /// A temporary folder of its own.
  final Future<Directory> Function() folder;

  /// How many verses are made ready at once. Fewer than [RecitationLibrary.borrow] keeps, so that none
  /// is taken away before it is decoded.
  static const _together = 3;

  /// Each preparation writes to its own files, so one given up on cannot spoil the next.
  int _made = 0;

  @override
  Future<VerseVoice> prepare({
    required int reciterId,
    required List<VerseRef> verses,
  }) async {
    final root = await folder();
    await root.create(recursive: true);
    final name = '${root.path}${Platform.pathSeparator}voice_${_made++}';
    final parts = [for (var i = 0; i < verses.length; i++) '${name}_$i.wav'];
    final times = <List<(double, double)>?>[];
    try {
      for (var from = 0; from < verses.length; from += _together) {
        times.addAll(
          await Future.wait([
            for (var i = from; i < verses.length && i < from + _together; i++)
              _part(reciterId, verses[i], parts[i]),
          ]),
        );
      }
      final path = '$name.wav';
      final (lengths, loudness) = await Isolate.run(_joiner(parts, path));
      return VerseVoice(
        path: path,
        lengths: lengths,
        times: times,
        loudness: loudness,
      );
    } finally {
      for (final part in parts) {
        final file = File(part);
        if (file.existsSync()) await file.delete();
      }
    }
  }

  /// Decodes [verse] into [to], and answers when each of its words is said, in seconds.
  Future<List<(double, double)>?> _part(
    int reciterId,
    VerseRef verse,
    String to,
  ) async {
    final asked = timings.of(reciterId: reciterId, verse: verse);
    final recording = await _recording(reciterId, verse);
    await encoder.decode(from: recording.toFilePath(), to: to);
    final words = await asked;
    return words == null
        ? null
        : [for (final (from, to) in words) (from / 1000, to / 1000)];
  }

  /// Made here so that nothing but the paths goes over to the other isolate.
  static (List<double>, List<double>) Function() _joiner(
    List<String> parts,
    String to,
  ) =>
      () => Wav.join(
        parts,
        to: to,
        lead: VerseTimeline.lead,
        gap: VerseTimeline.gap,
        tail: VerseTimeline.tail,
        loudnessRate: VerseVoice.loudnessRate,
      );

  Future<Uri> _recording(int reciterId, VerseRef verse) async {
    final kept = library.find(reciterId, verse);
    if (kept != null) return kept;
    final found = await repository.recitationAudioUrl(
      reciterId: reciterId,
      verse: verse,
    );
    return switch (found) {
      Success(:final value) => library.borrow(reciterId, verse, value),
      Err(:final failure) => throw failure,
    };
  }

  @override
  Future<void> clear() async {
    final root = await folder();
    if (root.existsSync()) await root.delete(recursive: true);
  }
}
