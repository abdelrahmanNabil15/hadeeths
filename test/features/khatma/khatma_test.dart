import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

void main() {
  // 8 February 2027 is a Monday and 1 Ramadan 1448; the last day is 29 days later.
  final start = DayKey(2027, 2, 8);

  Khatma khatma(Map<int, DayKey?> pages, {int days = 30, DayKey? adjusted}) =>
      Khatma(
        id: 'k',
        name: null,
        template: KhatmaTemplate.ramadan,
        startDay: start,
        endDay: start.addDays(days - 1),
        byPrayer: false,
        isActive: true,
        adjustedDay: adjusted,
        pages: pages,
      );

  Map<int, DayKey?> read(int from, int to, DayKey? day) => {
    for (var p = from; p <= to; p++) p: day,
  };

  group('the draft', () {
    KhatmaDraft draft({String? name, int days = 30, int page = 1}) =>
        KhatmaDraft(
          name: name,
          template: KhatmaTemplate.days,
          startDay: start,
          endDay: start.addDays(days - 1),
          startPage: page,
        );

    test('divides the mushaf over the days, rounding up', () {
      expect(draft().days, 30);
      expect(draft().wird, 21); // 604 / 30 = 20.1
      expect(draft(days: 15).wird, 41);
      expect(draft(days: 604).wird, 1);
      expect(draft(days: 1).wird, 604);
    });

    test('leaves out the pages before the starting one', () {
      expect(draft(page: 77).wird, 18); // 528 / 30
      expect(() => draft(page: 605), throwsRangeError);
    });

    test('refuses a last day before the first', () {
      expect(() => draft(days: 0), throwsArgumentError);
    });

    test('tidies the name, and a blank one is none', () {
      expect(draft(name: '  ختمة لأمي ').name, 'ختمة لأمي');
      expect(draft(name: '   ').name, isNull);
      expect(draft(name: 'أ' * 60).name, 'أ' * 40);
    });
  });

  group("today's wird", () {
    test('does not move while the user reads it', () {
      final before = KhatmaProgress.of(khatma({}), start);
      final during = KhatmaProgress.of(khatma(read(1, 8, start)), start);
      expect(before.wird, 21);
      expect(during.wird, 21);
      expect(during.readToday, 8);
      expect(during.leftToday, 13);
      expect(during.wirdDone, isFalse);
      final done = KhatmaProgress.of(khatma(read(1, 21, start)), start);
      expect(done.wirdDone, isTrue);
      expect(done.leftToday, 0);
    });

    test('reading more today makes the next days lighter', () {
      final p = KhatmaProgress.of(
        khatma(read(1, 100, start)),
        start.addDays(1),
      );
      expect(p.wird, 18); // 504 / 29
      expect(p.readToday, 0);
    });

    test('missed days spread over the days left', () {
      final p = KhatmaProgress.of(khatma({}), start.addDays(10));
      expect(p.wird, 31); // 604 / 20
      expect(p.daysLeft, 20);
      expect(p.missedDays, 10);
    });

    test('past the last day it is everything left', () {
      final p = KhatmaProgress.of(
        khatma(read(1, 600, start)),
        start.addDays(40),
      );
      expect(p.daysLeft, 0);
      expect(p.wird, 4);
    });

    test('before the first day it is the planned one', () {
      final p = KhatmaProgress.of(khatma({}), start.addDays(-5));
      expect(p.startsIn, 5);
      expect(p.wird, 21);
      expect(p.missedDays, 0);
    });
  });

  group('missed days', () {
    test('stop at the last day read, and end once reading starts again', () {
      final pages = read(1, 21, start);
      expect(KhatmaProgress.of(khatma(pages), start.addDays(4)).missedDays, 3);
      expect(
        KhatmaProgress.of(
          khatma({...pages, 22: start.addDays(4)}),
          start.addDays(4),
        ).missedDays,
        0,
      );
    });

    test('are not counted again once answered', () {
      final p = KhatmaProgress.of(
        khatma({}, adjusted: start.addDays(4)),
        start.addDays(4),
      );
      expect(p.missedDays, 0);
      expect(
        KhatmaProgress.of(
          khatma({}, adjusted: start.addDays(4)),
          start.addDays(5),
        ).missedDays,
        1,
      );
    });
  });

  group('how far it is', () {
    test('the next page is the first one unread, past any read ahead', () {
      final p = KhatmaProgress.of(
        khatma({...read(1, 76, null), ...read(77, 80, start), 200: start}),
        start,
      );
      expect(p.nextPage, 81);
      expect(p.read, 81);
      expect(p.readToday, 5);
    });

    test('a juz counts only when all its pages are read', () {
      final (first, last) = KhatmaProgress.juzPages(1);
      expect((first, last), (1, 21));
      expect(KhatmaProgress.juzPages(30), (582, 604));
      final part = KhatmaProgress.of(khatma(read(1, 20, start)), start);
      expect(part.juzDone, 0);
      expect(part.juz.first, closeTo(20 / 21, 0.001));
      expect(KhatmaProgress.of(khatma(read(1, 21, start)), start).juzDone, 1);
    });

    test('the thirty juz cover every page once', () {
      var next = 1;
      for (var juz = 1; juz <= 30; juz++) {
        final (first, last) = KhatmaProgress.juzPages(juz);
        expect(first, next, reason: 'juz $juz');
        next = last + 1;
      }
      expect(next, 605);
    });

    test('100% only when every page is read', () {
      expect(KhatmaProgress.of(khatma(read(1, 603, start)), start).percent, 99);
      final all = KhatmaProgress.of(khatma(read(1, 604, start)), start);
      expect(all.percent, 100);
      expect(all.nextPage, isNull);
      expect(all.juzDone, 30);
    });
  });

  test('the week runs Saturday to Friday, with the share read each day', () {
    final day = start.addDays(1); // Tuesday
    final p = KhatmaProgress.of(
      khatma({...read(1, 21, start), ...read(22, 31, day)}),
      day,
    );
    expect(p.week.first.day.weekday, DateTime.saturday);
    expect(p.week.last.day.weekday, DateTime.friday);
    expect(p.week[2].day, start);
    expect(p.week[2].share, 1);
    expect(p.week[3].share, closeTo(10 / p.wird, 0.001));
    expect(p.week[4].share, 0);
  });
}
