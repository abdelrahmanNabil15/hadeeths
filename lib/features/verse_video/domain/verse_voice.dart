import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

/// The chosen verses as one reciter says them, in one file.
class VerseVoice extends Equatable {
  const VerseVoice({
    required this.path,
    required this.lengths,
    required this.times,
    required this.loudness,
  });

  /// A WAV file that begins with the film: the silence before the first verse is in it.
  final String path;

  /// How long each verse is, in seconds.
  final List<double> lengths;

  /// When each word of each verse is heard; null for a verse whose recording has no times.
  final List<List<(double, double)>?> times;

  /// How loud the voice is, 0 to 1, [loudnessRate] times a second.
  final List<double> loudness;

  static const loudnessRate = 30;

  @override
  List<Object?> get props => [path, lengths, times, loudness];
}

abstract interface class VerseVoiceSource {
  /// Fetches the recordings of [verses] by [reciterId], in order, and joins them. Throws a
  /// `Failure` when one cannot be had.
  Future<VerseVoice> prepare({
    required int reciterId,
    required List<VerseRef> verses,
  });

  /// Removes what [prepare] made.
  Future<void> clear();
}

/// When each word of a verse is heard, in milliseconds from the start of the verse's recording.
abstract interface class WordTimings {
  /// Null when the source has none. Never throws.
  Future<List<(int, int)>?> of({
    required int reciterId,
    required VerseRef verse,
  });
}
