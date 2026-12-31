import 'package:mynewapp/features/quran/data/quran_content_remote_data_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/verse_video/domain/verse_voice.dart';

class WordTimingsImpl implements WordTimings {
  const WordTimingsImpl(this._remote);

  final QuranContentRemoteDataSource _remote;

  @override
  Future<List<(int, int)>?> of({
    required int reciterId,
    required VerseRef verse,
  }) async {
    try {
      final times = await _remote.fetchVerseWordTimes(
        reciterId: reciterId,
        sura: verse.sura,
        verse: verse.verse,
      );
      return inOrder(times);
    } on Object {
      // The words are then shared out by their length.
      return null;
    }
  }

  /// [times] as a list, when it has every word from the first and they follow each other. A word
  /// missing in the middle takes the end of the one before it.
  static List<(int, int)>? inOrder(Map<int, (int, int)> times) {
    if (times.isEmpty) return null;
    final count = times.keys.reduce((a, b) => a > b ? a : b);
    if (times.length < count * 0.8) return null;
    final out = <(int, int)>[];
    var last = 0;
    for (var word = 1; word <= count; word++) {
      final (from, to) = times[word] ?? (last, last + 1);
      if (from < last - 1500) return null;
      final start = from < last ? last : from;
      last = to > start ? to : start + 1;
      out.add((start, last));
    }
    return out;
  }
}
