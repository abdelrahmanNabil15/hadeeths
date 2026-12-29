import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/khatma_widget_snapshot.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

void main() {
  final start = DayKey(2027, 2, 8);

  Khatma khatma(int read, DayKey? day, {String? name}) => Khatma(
    id: 'k',
    name: name,
    template: KhatmaTemplate.ramadan,
    startDay: start,
    endDay: start.addDays(29),
    byPrayer: false,
    isActive: true,
    pages: {for (var p = 1; p <= read; p++) p: day},
  );

  List<String> lines(Khatma? k, DayKey today, {String language = 'ar'}) =>
      buildKhatmaWidgetSnapshot(
        khatma: k,
        l10n: lookupAppLocalizations(Locale(language)),
        today: today,
      ).split('\n');

  test('today, then each coming day as it will stand', () {
    final out = lines(khatma(8, start), start);
    expect(out[0], khatmaWidgetHeader);
    expect(out.skip(2), hasLength(khatmaWidgetDays));
    final today = out[2].split('\t'), tomorrow = out[3].split('\t');
    expect(int.parse(today[0]), DateTime(2027, 2, 8).millisecondsSinceEpoch);
    expect(today.sublist(1), ['381', '8', 'ختمة رمضان', 'ورد اليوم · 8 من 21']);
    expect(tomorrow[1], '0', reason: 'a new wird');
    expect(tomorrow[2], '0');
  });

  test('a first page shows in its juz and only a whole one is full', () {
    final juz = lines(khatma(22, start), start)[1].split(',').map(int.parse);
    expect(juz, hasLength(30));
    expect(juz.first, 1000);
    expect(juz.elementAt(1), inInclusiveRange(1, 999));
    expect(juz.elementAt(2), 0);
  });

  test('a finished wird, a khatma still to start, and none at all', () {
    expect(lines(khatma(21, start), start)[2], endsWith('أتممت ورد اليوم'));
    final waiting = lines(khatma(0, null), start.addDays(-2));
    expect(waiting[2].split('\t')[1], '-1');
    expect(waiting[2], endsWith('تبدأ بعد يومين'));
    expect(waiting[4], contains('ورد اليوم'), reason: 'its first day');
    final none = lines(null, start, language: 'en');
    expect(none, hasLength(3));
    expect(none[2], endsWith('\tKhatma\tStart a khatma'));
  });

  test("the user's own name cannot break the lines", () {
    final out = lines(khatma(0, null, name: 'a\tb\nc'), start);
    expect(out[2].split('\t'), hasLength(5));
    expect(out[2].split('\t')[3], 'a b c');
  });
}
