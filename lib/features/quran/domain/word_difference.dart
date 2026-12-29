import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

/// How a word of another reading differs from Hafs.
enum WordChange {
  /// Another word, or another form of it.
  word,

  /// The same word, said another way.
  sound,
}

/// Some words in a row: the first, and how many more go with it.
class WordSpan extends Equatable {
  const WordSpan(this.first, [this.more = 0]);

  final int first;
  final int more;

  /// These and the word before them.
  WordSpan get withBefore => WordSpan(first - 1, more + 1);

  @override
  List<Object?> get props => [first, more];
}

/// A word of a reading that differs from Hafs, among those in the place of a Hafs verse.
class WordDifference extends Equatable {
  const WordDifference({
    required this.word,
    required this.change,
    required this.hafs,
    this.heard,
    this.hafsHeard,
  });

  /// Which word, from 0.
  final int word;
  final WordChange change;

  /// The words Hafs has in its place, from 0; the opening basmala of a sura is not counted.
  final WordSpan hafs;

  /// The word in the times of the reading's recordings, from 1 in its own verse, where they do not
  /// count as the text does.
  final WordSpan? heard;

  /// The same for the recordings of Hafs.
  final WordSpan? hafsHeard;

  static final _letter = RegExp('[ء-غف-يٱ]');

  /// The words of [text], without the pause marks that stand by themselves.
  static List<String> wordsOf(String text) => [
    for (final word in text.split(' '))
      if (isWord(word)) word,
  ];

  static bool isWord(String token) => _letter.hasMatch(token);

  /// Whether [word] begins with an alif that is not said when going on: its first sound is where the
  /// word before ends (`qada aflaha`), so it can only be heard with it.
  static bool isJoined(String word) =>
      word.startsWith('ا') || word.startsWith('ٱ');

  static final _item = RegExp(
    r'^(\d+)([rb])(?:@(\d+)(?:\+(\d+))?)?(?:#(\d+)(?:\+(\d+))?)?(?:~(\d+)(?:\+(\d+))?)?$',
  );

  /// Reads a file made by `tool/build_riwaya_differences.py`, where its format is. Anything else is
  /// refused with a [FormatException].
  static Map<VerseRef, List<WordDifference>> parse(String source) {
    final all = <VerseRef, List<WordDifference>>{};
    for (final line in source.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final fields = line.split('|');
      final sura = int.tryParse(fields.first);
      final verse = fields.length == 3 ? int.tryParse(fields[1]) : null;
      if (sura == null || verse == null) {
        throw FormatException('not sura|verse|words', line);
      }
      all[VerseRef(sura, verse)] = [
        for (final item in fields[2].split(' ')) _read(item),
      ];
    }
    return all;
  }

  static WordDifference _read(String item) {
    final match = _item.firstMatch(item);
    if (match == null) throw FormatException('not a word', item);
    final word = int.parse(match[1]!);
    WordSpan? span(int group) => switch (match[group]) {
      final first? => WordSpan(
        int.parse(first),
        int.parse(match[group + 1] ?? '0'),
      ),
      null => null,
    };
    return WordDifference(
      word: word,
      change: match[2] == 'r' ? WordChange.word : WordChange.sound,
      hafs: span(3) ?? WordSpan(word),
      heard: span(5),
      hafsHeard: span(7),
    );
  }

  @override
  List<Object?> get props => [word, change, hafs, heard, hafsHeard];
}
