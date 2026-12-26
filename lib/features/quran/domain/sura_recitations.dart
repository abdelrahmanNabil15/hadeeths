import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/sura_recitation_list.dart';

/// One reciter's recording of the mushaf, or of part of it, as a file for each sura.
class SuraRecitation {
  const SuraRecitation._({
    required this.id,
    required this.code,
    required this.arabic,
    required this.latin,
    required this.style,
    required this.megabytes,
    required this.missing,
    required this.wellKnown,
  });

  /// Reads a line of [suraRecitationList].
  factory SuraRecitation._read(String line) {
    final [id, code, arabic, latin, style, megabytes, missing] = line.split(
      '|',
    );
    return SuraRecitation._(
      id: SuraRecitations.firstId + int.parse(id.replaceFirst('*', '')),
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
    for (final line in suraRecitationList.trim().split('\n'))
      if (SuraRecitation._read(line) case final recitation)
        recitation.id: recitation,
  };

  static Iterable<SuraRecitation> get all => _all.values;

  static SuraRecitation? of(int reciterId) => _all[reciterId];

  static bool has(int reciterId) => reciterId >= firstId;

  /// The suras not to be had from [reciterId], in order.
  static Set<int> missing(int reciterId) => of(reciterId)?.missing ?? const {};
}

/// A part of a longer recording, in milliseconds: written in the address after the `#`, so that
/// it goes wherever an address does.
class AudioPiece extends Equatable {
  const AudioPiece(this.file, this.from, this.to);

  final Uri file;
  final int from;
  final int to;

  static final _fragment = RegExp(r'^t=(\d+)-(\d+)$');

  /// Null when [address] is a whole recording.
  static AudioPiece? of(Uri address) {
    final match = _fragment.firstMatch(address.fragment);
    if (match == null) return null;
    return AudioPiece(
      address.removeFragment(),
      int.parse(match[1]!),
      int.parse(match[2]!),
    );
  }

  Uri get address => file.replace(fragment: 't=$from-$to');

  @override
  List<Object?> get props => [file, from, to];
}
