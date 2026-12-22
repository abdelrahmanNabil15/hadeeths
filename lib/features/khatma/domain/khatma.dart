import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/quran_structure.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// How the length of a khatma was chosen; it only decides the name shown when the user gave none.
enum KhatmaTemplate {
  ramadan('ramadan'),
  days('days');

  const KhatmaTemplate(this.id);

  final String id;

  static KhatmaTemplate fromId(String id) =>
      values.firstWhere((t) => t.id == id, orElse: () => days);
}

/// Whole days from [from] to [to] (negative when [to] is earlier).
int daysBetween(DayKey from, DayKey to) => to.date.difference(from.date).inDays;

/// Pages a day needed to read [pages] in [days] days.
int wirdFor({required int pages, required int days}) =>
    pages <= 0 ? 0 : (pages / math.max(1, days)).ceil();

/// What the user asked for when starting a khatma.
class KhatmaDraft extends Equatable {
  KhatmaDraft({
    String? name,
    required this.template,
    required this.startDay,
    required this.endDay,
    this.startPage = 1,
    this.byPrayer = false,
  }) : name = cleanName(name) {
    if (endDay.compareTo(startDay) < 0) {
      throw ArgumentError.value(endDay, 'endDay', 'before the first day');
    }
    RangeError.checkValueInInterval(
      startPage,
      1,
      QuranStructure.pageCount,
      'startPage',
    );
  }

  static const maxNameLength = 40;

  /// Trimmed and at most [maxNameLength] characters; null when nothing was written.
  static String? cleanName(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final runes = text.runes;
    return runes.length <= maxNameLength
        ? text
        : String.fromCharCodes(runes.take(maxNameLength)).trim();
  }

  final String? name;
  final KhatmaTemplate template;
  final DayKey startDay;

  /// The last day of reading, included.
  final DayKey endDay;

  /// Pages before this one were read before the khatma started.
  final int startPage;

  /// Show the wird divided over the five prayers.
  final bool byPrayer;

  int get days => daysBetween(startDay, endDay) + 1;

  int get wird =>
      wirdFor(pages: QuranStructure.pageCount - startPage + 1, days: days);

  @override
  List<Object?> get props => [
    name,
    template,
    startDay,
    endDay,
    startPage,
    byPrayer,
  ];
}

/// One khatma as stored: its plan, and the day each page was read.
class Khatma extends Equatable {
  const Khatma({
    required this.id,
    required this.name,
    required this.template,
    required this.startDay,
    required this.endDay,
    required this.byPrayer,
    required this.isActive,
    required this.pages,
    this.completedDay,
    this.adjustedDay,
  });

  /// Khatmas that can be under way at once.
  static const maxOpen = 5;

  final String id;

  /// Null when the user gave none; the screens then use a name of their own.
  final String? name;
  final KhatmaTemplate template;
  final DayKey startDay;
  final DayKey endDay;
  final bool byPrayer;

  /// The one shown on Home and in the reader.
  final bool isActive;

  /// The day the last page was read; null while it is under way.
  final DayKey? completedDay;

  /// The day the user last answered what to do about missed days.
  final DayKey? adjustedDay;

  /// Read pages, with the day each was read; null for pages read before the khatma started.
  final Map<int, DayKey?> pages;

  bool get isComplete => completedDay != null;

  @override
  List<Object?> get props => [
    id,
    name,
    template,
    startDay,
    endDay,
    byPrayer,
    isActive,
    completedDay,
    adjustedDay,
    pages,
  ];
}

/// One day of the week row: how much of that day's wird was read, 0 to 1.
class KhatmaDay extends Equatable {
  const KhatmaDay(this.day, this.share);

  final DayKey day;
  final double share;

  @override
  List<Object?> get props => [day, share];
}

/// Where a khatma stands on a day. Everything is worked out from the pages read; the wird itself
/// is never stored, so missed days and extra reading both spread over the days left.
class KhatmaProgress extends Equatable {
  const KhatmaProgress._({
    required this.read,
    required this.nextPage,
    required this.wird,
    required this.readToday,
    required this.daysLeft,
    required this.startsIn,
    required this.missedDays,
    required this.juz,
    required this.week,
  });

  factory KhatmaProgress.of(Khatma khatma, DayKey today) {
    final perDay = <DayKey, int>{};
    for (final day in khatma.pages.values) {
      if (day != null) perDay[day] = (perDay[day] ?? 0) + 1;
    }
    int readBefore(DayKey day) => khatma.pages.values
        .where((read) => read == null || read.compareTo(day) < 0)
        .length;

    // Fixed for the whole day: it counts from what was unread when the day began.
    int wirdOn(DayKey day) {
      final from = day.compareTo(khatma.startDay) < 0 ? khatma.startDay : day;
      return wirdFor(
        pages: total - readBefore(day),
        days: daysBetween(from, khatma.endDay) + 1,
      );
    }

    int? next;
    for (var page = 1; page <= total && next == null; page++) {
      if (!khatma.pages.containsKey(page)) next = page;
    }

    // Days in a row, up to yesterday, on which nothing was read.
    var since = khatma.startDay;
    final adjusted = khatma.adjustedDay;
    if (adjusted != null && adjusted.isAfter(since)) since = adjusted;
    var missed = 0;
    if (next != null && (perDay[today] ?? 0) == 0) {
      var day = today.addDays(-1);
      while (day.compareTo(since) >= 0 && (perDay[day] ?? 0) == 0) {
        missed++;
        day = day.addDays(-1);
      }
    }

    final saturday = today.addDays(-((today.weekday + 1) % 7));
    return KhatmaProgress._(
      read: khatma.pages.length,
      nextPage: next,
      wird: wirdOn(today),
      readToday: perDay[today] ?? 0,
      daysLeft: math.max(0, daysBetween(today, khatma.endDay) + 1),
      startsIn: math.max(0, daysBetween(today, khatma.startDay)),
      missedDays: missed,
      juz: [
        for (var juz = 1; juz <= QuranStructure.juzCount; juz++)
          _shareOfJuz(juz, khatma.pages),
      ],
      week: [
        for (var i = 0; i < 7; i++)
          () {
            final day = saturday.addDays(i);
            final count = perDay[day] ?? 0;
            return KhatmaDay(
              day,
              count == 0 ? 0 : math.min(1, count / math.max(1, wirdOn(day))),
            );
          }(),
      ],
    );
  }

  static const total = QuranStructure.pageCount;

  /// The pages of [juz], first and last.
  static (int, int) juzPages(int juz) {
    final structure = QuranStructure.madinah;
    int first(int j) => structure.pageOf(structure.juzStart(j));
    return (
      first(juz),
      juz == QuranStructure.juzCount ? total : first(juz + 1) - 1,
    );
  }

  static double _shareOfJuz(int juz, Map<int, DayKey?> pages) {
    final (first, last) = juzPages(juz);
    var read = 0;
    for (var page = first; page <= last; page++) {
      if (pages.containsKey(page)) read++;
    }
    return read / (last - first + 1);
  }

  /// Pages read so far.
  final int read;

  /// The first page not read yet; null once every page is.
  final int? nextPage;

  /// Pages to read today, as it stood when the day began.
  final int wird;
  final int readToday;

  /// Days of the plan left, today included; zero once its last day has passed.
  final int daysLeft;

  /// Days until its first day; zero once it has started.
  final int startsIn;

  /// Days in a row before today with nothing read, since the user last answered about them.
  final int missedDays;

  /// How much of each of the thirty juz is read, 0 to 1.
  final List<double> juz;

  /// Saturday to Friday, the week today is in.
  final List<KhatmaDay> week;

  int get left => total - read;

  int get leftToday => math.max(0, wird - readToday);

  bool get wirdDone => wird > 0 && readToday >= wird;

  /// Whole percent, so 100 only when every page is read.
  int get percent => read * 100 ~/ total;

  int get juzDone => juz.where((share) => share == 1).length;

  double get wirdShare => wird == 0 ? 0 : math.min(1, readToday / wird);

  @override
  List<Object?> get props => [
    read,
    nextPage,
    wird,
    readToday,
    daysLeft,
    startsIn,
    missedDays,
    juz,
    week,
  ];
}

/// The choice offered when the user fell behind: read a little more each day, or finish later at
/// the planned pace.
class KhatmaCatchUp extends Equatable {
  const KhatmaCatchUp._({
    required this.missedDays,
    required this.spreadWird,
    required this.extendedEnd,
    required this.extraDays,
    required this.extendedWird,
  });

  /// Null when there is nothing to settle: no day was missed and the last one has not passed, or
  /// the plan still ends on time at its own pace.
  static KhatmaCatchUp? of(
    Khatma khatma,
    KhatmaProgress progress,
    DayKey today,
  ) {
    if (khatma.isComplete || progress.startsIn > 0) return null;
    if (progress.missedDays == 0 && progress.daysLeft > 0) return null;
    final before = khatma.pages.values.where((day) => day == null).length;
    final planned = wirdFor(
      pages: KhatmaProgress.total - before,
      days: daysBetween(khatma.startDay, khatma.endDay) + 1,
    );
    final end = today.addDays((progress.left / planned).ceil() - 1);
    final extra = daysBetween(khatma.endDay, end);
    if (extra <= 0) return null;
    return KhatmaCatchUp._(
      missedDays: progress.missedDays,
      spreadWird: progress.wird,
      extendedEnd: end,
      extraDays: extra,
      extendedWird: planned,
    );
  }

  final int missedDays;

  /// Pages a day when the last day stays.
  final int spreadWird;
  final DayKey extendedEnd;
  final int extraDays;

  /// Pages a day when it moves to [extendedEnd].
  final int extendedWird;

  @override
  List<Object?> get props => [
    missedDays,
    spreadWird,
    extendedEnd,
    extraDays,
    extendedWird,
  ];
}
