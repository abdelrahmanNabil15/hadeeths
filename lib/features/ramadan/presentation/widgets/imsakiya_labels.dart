import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// "5:13 ص" / "5:38 م" (AM and PM in English) for a wall-clock value. Latin digits always: the
/// Arabic-Indic zero reads as a dot in Cairo, and a table of times is read at a glance.
String imsakiyaTime(AppLocalizations l10n, DateTime wallClock) {
  final hour = wallClock.hour % 12 == 0 ? 12 : wallClock.hour % 12;
  final minute = wallClock.minute.toString().padLeft(2, '0');
  final morning = wallClock.hour < 12;
  final suffix = l10n.localeName == 'ar'
      ? (morning ? 'ص' : 'م')
      : (morning ? 'AM' : 'PM');
  return '$hour:$minute $suffix';
}

/// "8 February" for the row's date, with Latin digits.
String imsakiyaDate(AppLocalizations l10n, ImsakiyaRow row) =>
    '${row.date.day} ${gregorianMonthName(l10n, row.date.month)}';

/// "February – March 2027" (or "February 2027" when it falls in one month).
String imsakiyaMonths(AppLocalizations l10n, Imsakiya table) {
  final first = table.rows.first.date;
  final last = table.rows.last.date;
  final start = gregorianMonthName(l10n, first.month);
  if (first.month == last.month) return '$start ${first.year}';
  return '$start – ${gregorianMonthName(l10n, last.month)} ${last.year}';
}
