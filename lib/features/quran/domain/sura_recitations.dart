import 'package:equatable/equatable.dart';

/// Reciters whose recordings are a file for each sura, with the time every verse starts and ends.
/// Only the ones listed here are offered: on 2026-12-25 their times were compared with the sound
/// itself, and the suras where the two disagree are left out, so no verse is ever cut in the
/// middle or shown over another.
abstract final class SuraRecitations {
  static const _missing = {
    // Yasser ad-Dussary: these two files were replaced after they were timed.
    97: {50, 92},
    // Khalifah al-Tunaiji: the times are of other recordings.
    161: {10, 13, 14, 72},
  };

  static bool has(int reciterId) => _missing.containsKey(reciterId);

  /// The suras not to be had from [reciterId], in order.
  static Set<int> missing(int reciterId) => _missing[reciterId] ?? const {};

  /// How far the source's times are from the sound; its al-Fatihah by al-Tunaiji is a little late.
  static int shift(int reciterId, int sura) =>
      reciterId == 161 && sura == 1 ? -250 : 0;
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
