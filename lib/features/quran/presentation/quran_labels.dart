import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The sura's name in the interface language (Arabic name, or its English transliteration).
String suraName(BuildContext context, int sura) => context.apiLanguage == 'ar'
    ? SuraNames.arabic(sura)
    : SuraNames.latin(sura);

/// A reciter's name in the interface language, and in the other one; null where it is the same.
(String, String?) reciterNames(BuildContext context, String name) {
  final arabic = ReciterNames.arabic(name);
  final latin = ReciterNames.latin(name);
  final (first, second) = context.apiLanguage == 'ar'
      ? (arabic, latin)
      : (latin, arabic);
  return (first, first == second ? null : second);
}

/// "84 suras", in the digits of the interface.
String suraCount(BuildContext context, int count) => context.l10n
    .quranSuraCount(count)
    .replaceAll('$count', context.digits.format(count));

/// How a reciter recites, in the interface language; the source's own word for one not known.
String recitationStyle(BuildContext context, String style) =>
    switch (style.toLowerCase()) {
      'murattal' => context.l10n.quranStyleMurattal,
      'mujawwad' => context.l10n.quranStyleMujawwad,
      'muallim' => context.l10n.quranStyleMuallim,
      _ => style,
    };

/// How [reciter] recites, after the reading when it is not Hafs.
String recitationWay(BuildContext context, Reciter reciter) {
  final style = recitationStyle(context, reciter.style ?? 'murattal');
  final riwaya = SuraRecitations.riwayaOf(reciter.id);
  return riwaya == QuranRiwaya.hafs
      ? style
      : '${riwayaName(context.l10n, riwaya)} · $style';
}

/// Style for Quran text: the reading font, right to left whatever the interface language, with
/// generous line height for the marks. Size follows the reading-size setting.
TextStyle quranTextStyle(BuildContext context, {required double scale}) =>
    TextStyle(
      fontFamily: AppFonts.quran,
      fontSize: AppTextSize.readingArabic * 1.15 * scale,
      height: AppLineHeight.readingArabic + 0.2,
      color: Theme.of(context).colorScheme.onSurface,
    );

String riwayaName(AppLocalizations l10n, QuranRiwaya riwaya) =>
    switch (riwaya) {
      QuranRiwaya.hafs => l10n.quranRiwayaHafs,
      QuranRiwaya.warsh => l10n.quranRiwayaWarsh,
      QuranRiwaya.qalun => l10n.quranRiwayaQalun,
    };

/// Where a reading is the one people read in.
String riwayaPlaces(AppLocalizations l10n, QuranRiwaya riwaya) =>
    switch (riwaya) {
      QuranRiwaya.hafs => l10n.quranRiwayaHafsWhere,
      QuranRiwaya.warsh => l10n.quranRiwayaWarshWhere,
      QuranRiwaya.qalun => l10n.quranRiwayaQalunWhere,
    };

extension RiwayaFont on TextStyle {
  /// This style in the font the words of [riwaya] are made for; no other font has all its signs.
  TextStyle forRiwaya(QuranRiwaya riwaya) => switch (riwaya) {
    QuranRiwaya.hafs => this,
    QuranRiwaya.warsh => copyWith(fontFamily: 'KFGQPCWarsh'),
    QuranRiwaya.qalun => copyWith(fontFamily: 'KFGQPCQalun'),
  };
}
