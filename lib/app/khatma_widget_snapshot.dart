import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// First line of every khatma snapshot; the widget ignores anything else.
const khatmaWidgetHeader = 'hadeeths-khatma 1';

/// The wird is a new one every day: the widget is told this many days ahead.
const khatmaWidgetDays = 14;

/// What the khatma widget shows, as plain lines like those of the prayer widget:
///
/// ```text
/// hadeeths-khatma 1
/// <how much of each juz is read, in thousandths, separated by commas>
/// <local midnight, UTC ms>\t<share of the wird in thousandths, or -1>\t<middle>\t<title>\t<line>
/// ```
///
/// One line for today and each coming day, as it will stand if nothing more is read. Without an
/// active khatma it invites the user to start one.
String buildKhatmaWidgetSnapshot({
  required Khatma? khatma,
  required AppLocalizations l10n,
  required DayKey today,
}) {
  String clean(String s) => s.replaceAll(RegExp(r'[\t\r\n]'), ' ');
  String line(DayKey day, int share, String middle, String title, String text) {
    final d = day.date;
    final midnight = DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
    return '$midnight\t$share\t$middle\t${clean(title)}\t${clean(text)}';
  }

  if (khatma == null) {
    return [
      khatmaWidgetHeader,
      '',
      line(today, -1, '', l10n.khatmaTitle, l10n.khatmaStart),
    ].join('\n');
  }
  final title =
      khatma.name ??
      switch (khatma.template) {
        KhatmaTemplate.ramadan => l10n.khatmaNameRamadan,
        KhatmaTemplate.days => l10n.khatmaNameMine,
      };
  final juz = KhatmaProgress.of(khatma, today).juz;
  return [
    khatmaWidgetHeader,
    [
      // A first page always shows, and only a finished juz is full.
      for (final share in juz)
        share <= 0
            ? 0
            : share >= 1
            ? 1000
            : (share * 1000).round().clamp(1, 999),
    ].join(','),
    for (var i = 0; i < khatmaWidgetDays; i++)
      () {
        final day = today.addDays(i);
        final p = KhatmaProgress.of(khatma, day);
        if (p.startsIn > 0) {
          final when = l10n.khatmaInDays(p.startsIn);
          return line(day, -1, '', title, l10n.khatmaStartsWhen(when));
        }
        return line(
          day,
          (p.wirdShare * 1000).round(),
          '${p.readToday}',
          title,
          p.wirdDone
              ? l10n.khatmaWirdDone
              : '${l10n.khatmaToday} · ${l10n.khatmaReadOf(p.readToday, p.wird)}',
        );
      }(),
  ].join('\n');
}
