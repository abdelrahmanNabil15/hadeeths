import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_cubit.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The reading the user reads in, for the places shown outside the reader. Places are kept by the
/// Hafs count; here they get the number, and the words, the reader shows for them.
class RiwayaInUse {
  const RiwayaInUse(this.riwaya, [this.text]);

  static const hafs = RiwayaInUse(QuranRiwaya.hafs);

  final QuranRiwaya riwaya;

  /// Null for Hafs, and until another reading is loaded.
  final RiwayaText? text;

  /// The number of the verse at [place]; null when it has none (the basmala of al-Fatiha outside
  /// Hafs) or it is not known yet, so that a number of another count is never shown.
  int? numberOf(VerseRef place) =>
      riwaya == QuranRiwaya.hafs ? place.verse : text?.numberOf(place);

  /// The words at the place of [verse]; those of Hafs, with [QuranRiwaya.hafs], where this
  /// reading has none.
  (String, QuranRiwaya) wordsOf(Verse verse) {
    final words = [
      for (final part
          in text?.partsOf(VerseRef(verse.sura, verse.number)) ??
              const <RiwayaPart>[])
        if (part.words.isNotEmpty) part.words,
    ];
    return words.isEmpty
        ? (verse.text, QuranRiwaya.hafs)
        : (words.join(' '), riwaya);
  }

  int versesIn(int sura) => RecitationSizes.versesIn(sura, riwaya);

  /// Where verse [number] of [sura], in this reading's count, begins.
  VerseRef placeOf(int sura, int number) =>
      text?.placeOf(sura, number) ?? VerseRef(sura, number);
}

/// Where the other readings come from, when they are offered.
RiwayaSource? riwayatOf(QuranCubit cubit) =>
    cubit.features.quranRiwayat ? cubit.riwayat : null;

/// "Al-Baqarah, verse 5", by the count of [inUse].
String continueAt(BuildContext context, VerseRef place, RiwayaInUse inUse) {
  final sura = suraName(context, place.sura);
  final number = inUse.numberOf(place);
  return number == null
      ? sura
      : context.l10n.quranContinueAt(sura, context.digits.format(number));
}

/// The reading in use, loaded. Hafs when it cannot be read, as in the reader.
Future<RiwayaInUse> loadRiwayaInUse(
  RiwayaSource? source,
  QuranRiwaya riwaya,
) async {
  if (source == null || riwaya == QuranRiwaya.hafs) return RiwayaInUse.hafs;
  try {
    return RiwayaInUse(riwaya, await source.load(riwaya));
  } on Object {
    return RiwayaInUse.hafs;
  }
}

/// Builds with the reading in use, again when it is loaded and when another is chosen.
class RiwayaInUseBuilder extends StatefulWidget {
  const RiwayaInUseBuilder({
    super.key,
    required this.source,
    required this.builder,
  });

  /// Null when the other readings are not offered: always Hafs then.
  final RiwayaSource? source;
  final Widget Function(BuildContext context, RiwayaInUse inUse) builder;

  @override
  State<RiwayaInUseBuilder> createState() => _RiwayaInUseBuilderState();
}

class _RiwayaInUseBuilderState extends State<RiwayaInUseBuilder> {
  var _inUse = RiwayaInUse.hafs;
  var _asked = QuranRiwaya.hafs;

  Future<void> _load(QuranRiwaya riwaya) async {
    final loaded = await loadRiwayaInUse(widget.source, riwaya);
    if (mounted && _asked == riwaya) setState(() => _inUse = loaded);
  }

  @override
  Widget build(BuildContext context) {
    final riwaya = widget.source == null
        ? QuranRiwaya.hafs
        : context.select((SettingsCubit c) => c.state.quranRiwaya);
    if (riwaya != _asked) {
      _asked = riwaya;
      _inUse = RiwayaInUse(riwaya);
      if (riwaya != QuranRiwaya.hafs) unawaited(_load(riwaya));
    }
    return widget.builder(context, _inUse);
  }
}
