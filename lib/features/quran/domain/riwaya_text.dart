import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// Some words of a verse as another reading has them, and the number of that reading's own verse
/// if one ends after them.
class RiwayaPart extends Equatable {
  const RiwayaPart(this.words, this.number, {this.verse});

  /// Exactly as in the source file; may be empty when a verse ends where the last one did.
  final String words;
  final int? number;

  /// The reading's own verse the words are of, when it goes on after them.
  final int? verse;

  /// The reading's own verse the words are of.
  int? get ofVerse => number ?? verse;

  @override
  List<Object?> get props => [words, number, verse];
}

/// The Quran in a reading other than Hafs, looked up by the verses of the Hafs count: every place
/// the app keeps (bookmarks, the khatma, the mushaf's pages) means the same words in any reading.
/// Its own verse numbers are only what is shown.
class RiwayaText {
  RiwayaText._(this.riwaya, this._parts);

  /// The verses of the Madani count, which both Warsh and Qalun follow here.
  static const verseCount = 6214;

  final QuranRiwaya riwaya;
  final Map<VerseRef, List<RiwayaPart>> _parts;

  /// What this reading has in the place of [verse]. Empty for (1:1): the basmala is not one of its
  /// verses.
  List<RiwayaPart> partsOf(VerseRef verse) => _parts[verse] ?? const [];

  /// The number, in this reading, of the verse the words of [verse] begin.
  int? numberOf(VerseRef verse) {
    for (final part in partsOf(verse)) {
      if (part.words.isNotEmpty) return part.ofVerse;
    }
    return partsOf(verse).firstOrNull?.ofVerse;
  }

  /// The place where this reading's own verse [number] of [sura] begins; null when it has none.
  VerseRef? placeOf(int sura, int number) {
    for (
      var place = VerseRef(sura, sura == 1 ? 2 : 1);
      _parts.containsKey(place);
      place = VerseRef(sura, place.verse + 1)
    ) {
      for (final part in partsOf(place)) {
        if (part.words.isNotEmpty && part.ofVerse == number) return place;
      }
    }
    return null;
  }

  /// Reads a file of `sura|Hafs verse|words #n words` lines, where `#n` ends the reading's own verse
  /// n; lines starting with `#` are its notice. A verse missing, repeated or out of order, in either
  /// count, is refused with a [FormatException], so a damaged file is never shown.
  factory RiwayaText.parse(
    QuranRiwaya riwaya,
    String source, {
    int expectedPlaces = QuranText.verseCount - 1,
    int expectedVerses = verseCount,
  }) {
    final parts = <VerseRef, List<RiwayaPart>>{};
    var last = const VerseRef(1, 1);
    var number = 0;
    var total = 0;
    for (final line in source.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final fields = line.split('|');
      final sura = int.tryParse(fields.first);
      final verse = fields.length == 3 ? int.tryParse(fields[1]) : null;
      if (sura == null || verse == null) {
        throw FormatException('not sura|verse|words', line);
      }
      final next = sura == last.sura + 1 && verse == 1;
      if (!next && (sura != last.sura || verse != last.verse + 1)) {
        throw FormatException('$sura:$verse after ${last.sura}:${last.verse}');
      }
      if (next) number = 0;
      last = VerseRef(sura, verse);
      final found = <RiwayaPart>[];
      var words = <String>[];
      for (final word in fields[2].split(' ')) {
        if (!word.startsWith('#')) {
          words.add(word);
          continue;
        }
        if (int.tryParse(word.substring(1)) != number + 1) {
          throw FormatException('$sura:$verse: $word after $number');
        }
        found.add(RiwayaPart(words.join(' '), ++number));
        words = [];
        total++;
      }
      if (words.isNotEmpty) {
        found.add(RiwayaPart(words.join(' '), null, verse: number + 1));
      }
      parts[last] = List.unmodifiable(found);
    }
    if (parts.length != expectedPlaces || total != expectedVerses) {
      throw FormatException('found ${parts.length} places, $total verses');
    }
    return RiwayaText._(riwaya, parts);
  }
}

/// Where the other readings come from.
abstract interface class RiwayaSource {
  /// The text of [riwaya] (not Hafs, which is the app's own text), read and checked once.
  Future<RiwayaText> load(QuranRiwaya riwaya);
}
