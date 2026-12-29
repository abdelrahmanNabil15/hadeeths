import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/sura_recitation_list.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// One reciter's recording of the mushaf, or of part of it, as a file for each sura.
class SuraRecitation {
  const SuraRecitation._({
    required this.id,
    required this.riwaya,
    required this.code,
    required this.arabic,
    required this.latin,
    required this.style,
    required this.megabytes,
    required this.missing,
    required this.wellKnown,
  });

  /// Reads a line of the list of [riwaya].
  factory SuraRecitation._read(QuranRiwaya riwaya, String line) {
    final [id, code, arabic, latin, style, megabytes, missing] = line.split(
      '|',
    );
    return SuraRecitation._(
      id: SuraRecitations.firstId + int.parse(id.replaceFirst('*', '')),
      riwaya: riwaya,
      code: code,
      arabic: arabic,
      latin: latin,
      style: style,
      megabytes: int.parse(megabytes),
      wellKnown: id.startsWith('*'),
      missing: {
        for (final part in missing.split(','))
          if (part.split('-') case [
            final first,
            ...final rest,
          ] when first.isNotEmpty)
            for (
              var sura = int.parse(first);
              sura <= int.parse(rest.firstOrNull ?? first);
              sura++
            )
              sura,
      },
    );
  }

  final int id;

  /// The reading it is in.
  final QuranRiwaya riwaya;

  /// Where the source keeps it.
  final String code;
  final String arabic;
  final String latin;
  final String style;

  /// All of it, on the device.
  final int megabytes;

  /// The suras not to be had, in order.
  final Set<int> missing;

  /// Shown among the first.
  final bool wellKnown;
}

/// The recordings of MP3Quran.net, in files of a sura each, with the time every verse starts and
/// ends. The list is part of the app, not asked for: each recording in it was compared with its times.
abstract final class SuraRecitations {
  /// Quran Foundation's own reciters have ids below this.
  static const firstId = 100000;

  static final Map<int, SuraRecitation> _all = {
    for (final (riwaya, list) in [
      (QuranRiwaya.hafs, suraRecitationList),
      (QuranRiwaya.warsh, warshRecitationList),
      (QuranRiwaya.qalun, qalunRecitationList),
    ])
      for (final line in list.trim().split('\n'))
        if (SuraRecitation._read(riwaya, line) case final recitation)
          recitation.id: recitation,
  };

  static Iterable<SuraRecitation> get all => _all.values;

  static SuraRecitation? of(int reciterId) => _all[reciterId];

  static bool has(int reciterId) => reciterId >= firstId;

  /// The reading [reciterId] recites in: Quran Foundation's are all of Hafs.
  static QuranRiwaya riwayaOf(int reciterId) =>
      of(reciterId)?.riwaya ?? QuranRiwaya.hafs;

  /// One voice in every reading, to hear a word said each way: Mahmoud Khalil al-Husary's
  /// recordings, by reading, with their ids. That of Hafs is not in the list, where Quran
  /// Foundation has him already.
  static (int id, String code) sameVoice(QuranRiwaya riwaya) =>
      switch (riwaya) {
        QuranRiwaya.hafs => (firstId + 113, 'mahmoud-husary/r1'),
        QuranRiwaya.warsh => (firstId + 115, 'mahmoud-husary/r3'),
        QuranRiwaya.qalun => (firstId + 221, 'mahmoud-husary/r5'),
      };

  /// The suras not to be had from [reciterId], in order.
  static Set<int> missing(int reciterId) => of(reciterId)?.missing ?? const {};
}

/// A part of a longer recording, in milliseconds: written in the address after the `#`, so that
/// it goes wherever an address does.
class AudioPiece extends Equatable {
  const AudioPiece(this.file, this.from, this.to, {this.words = false});

  final Uri file;
  final int from;
  final int to;

  /// Some words out of a verse, which run on from the one before and into the next: their edges are
  /// softened, where a verse is cut in the pauses around it.
  final bool words;

  static final _fragment = RegExp(r'^([tw])=(\d+)-(\d+)$');

  /// Null when [address] is a whole recording.
  static AudioPiece? of(Uri address) {
    final match = _fragment.firstMatch(address.fragment);
    if (match == null) return null;
    return AudioPiece(
      address.removeFragment(),
      int.parse(match[2]!),
      int.parse(match[3]!),
      words: match[1] == 'w',
    );
  }

  Uri get address => file.replace(fragment: '${words ? 'w' : 't'}=$from-$to');

  @override
  List<Object?> get props => [file, from, to, words];
}
