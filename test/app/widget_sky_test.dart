import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/widget_sky.dart';
import 'package:mynewapp/app/widget_snapshot.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/prayer_times/data/adhan_prayer_times_calculator.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../support/prayer_fakes.dart';

final _calendar = RamadanCalendar(
  converter: const HijriCoreConverter(),
  settings: HijriSettings(),
);
final _season = _calendar.seasonFor(DateTime.utc(2027, 1, 20))!;

/// What the widget is sent at noon, Cairo time, on [date].
List<String> _lines(DateTime date, {String language = 'ar', bool on = true}) {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  return buildWidgetSnapshot(
    preferences: PrayerPreferences().withLocation(cairo.toLocation('ar')),
    calculator: const AdhanPrayerTimesCalculator(),
    l10n: lookupAppLocalizations(Locale(language)),
    digits: const Digits(arabicIndic: true),
    use24Hour: false,
    now: date.add(const Duration(hours: 10)),
    calendar: _calendar,
    ramadan: on,
  )!.split('\n');
}

typedef _Sky = ({
  int from,
  int to,
  int arc,
  String kind,
  int day,
  int of,
  String heading,
  String main,
  String footer,
  String caption,
});

/// The lines of Ramadan and Eid.
List<_Sky> _sky(DateTime date, {String language = 'ar'}) => [
  for (final s in _all(date, language: language))
    if (s.kind != 'prayer') s,
];

List<_Sky> _all(DateTime date, {String language = 'ar', bool on = true}) => [
  for (final l in _lines(date, language: language, on: on))
    if (l.split('\t') case [
      'sky',
      final from,
      final to,
      final arc,
      final kind,
      final day,
      final of,
      final heading,
      final main,
      final footer,
      final caption,
    ])
      (
        from: int.parse(from),
        to: int.parse(to),
        arc: int.parse(arc),
        kind: kind,
        day: int.parse(day),
        of: int.parse(of),
        heading: heading,
        main: main,
        footer: footer,
        caption: caption,
      ),
];

void main() {
  DateTime day(int n) => _season.start.add(Duration(days: n - 1));

  test('without Ramadan mode every line is an ordinary prayer', () {
    final sky = _all(day(3), on: false);
    expect(sky, isNotEmpty);
    expect(sky.every((s) => s.kind == 'prayer'), isTrue);
  });

  test('every moment counts down to the next prayer, with no gap', () {
    final sky = _all(DateTime.utc(2026, 10, 9), on: false);
    expect(sky, hasLength((widgetSnapshotDays + 1) * 6 - 1));
    for (var i = 1; i < sky.length; i++) {
      expect(sky[i].from, sky[i - 1].to);
    }
    final now = DateTime.utc(2026, 10, 9, 10).millisecondsSinceEpoch;
    final next = sky.firstWhere((s) => s.from <= now && s.to > now);
    expect(next.heading, 'العصر بعد');
    expect(next.main, isEmpty);
    expect(next.footer, matches(RegExp(r'^\d+:\d\d م$')));
    expect(next.caption, 'العصر ${next.footer}');
    expect(next.day, _calendar.dayOfMonth(DateTime.utc(2026, 10, 9)));
    final english = _all(DateTime.utc(2026, 10, 9), language: 'en').first;
    expect(english.heading, 'Sunrise in');
  });

  test('far from Ramadan nothing lies over the prayers', () {
    final lines = _lines(DateTime.utc(2026, 10, 9));
    expect(_sky(DateTime.utc(2026, 10, 9)), isEmpty);
    final days = lines.where((l) => l.startsWith('day')).toList();
    expect(days, hasLength(widgetSnapshotDays + 1), reason: 'yesterday too');
    expect(days.every((l) => l.split('\t').length == 7), isTrue);
  });

  test('the ten days before count down, and end at the first suhoor', () {
    final sky = _sky(day(1).subtract(const Duration(days: 12)));
    final before = sky.where((s) => s.kind == 'before').toList();
    expect(before.map((s) => s.day), [10, 9, 8, 7, 6, 5, 4, 3, 2, 1]);
    expect(before.first.heading, 'رمضان بعد');
    expect(before[0].main, '10 أيام');
    expect(before[8].main, 'يومين');
    expect(before[9].main, 'يوم واحد');
    final night = sky.firstWhere((s) => s.kind == 'night');
    expect(night.from, before.last.to);
    expect(night.day, 1);
  });

  test('a fasting day: to Maghrib, iftar, then to the next Fajr', () {
    final sky = _sky(day(12));
    final i = sky.indexWhere((s) => s.kind == 'fast' && s.day == 12);
    final fast = sky[i], iftar = sky[i + 1], night = sky[i + 2];
    expect(fast.heading, 'الإفطار بعد');
    expect(fast.main, isEmpty, reason: 'it counts down');
    expect(fast.footer, startsWith('المغرب '));
    expect(RegExp('[٠-٩]').hasMatch(fast.footer), isFalse);
    expect(fast.caption, '12 رمضان');
    expect(fast.of, _season.length);
    expect(iftar.kind, 'iftar');
    expect(iftar.from, fast.to);
    expect(iftar.main, 'حان الإفطار');
    expect(iftar.to - iftar.from, widgetIftarMinutes * 60000);
    expect(night.kind, 'night');
    expect(night.from, iftar.to);
    expect(night.arc, fast.to, reason: 'the arc starts at Maghrib');
    expect(night.day, 13);
    expect(night.footer, startsWith('الفجر '));
    expect(sky[i + 3].from, night.to, reason: 'the next fast follows');
  });

  test('before Fajr the night that began yesterday is still there', () {
    final sky = _sky(day(5));
    expect(sky.first.kind, 'fast');
    expect(sky.first.day, 4);
    expect(sky[2].kind, 'night');
    expect(sky[2].day, 5);
  });

  test('Eid lasts three days and starts at its Fajr, with no last suhoor', () {
    final sky = _sky(day(_season.length));
    expect(
      sky.where((s) => s.kind == 'night' && s.day > _season.length),
      isEmpty,
    );
    final eid = sky.where((s) => s.kind == 'eid').toList();
    expect(eid.map((s) => s.day), [1, 2, 3]);
    expect(eid.first.main, 'عيد مبارك');
    final lastIftar = sky.lastWhere((s) => s.kind == 'iftar');
    expect(eid.first.from, greaterThan(lastIftar.to));
    expect(sky.last.kind, 'eid');
  });

  test('periods are in order and never overlap', () {
    for (var n = -11; n <= _season.length + 4; n++) {
      final sky = _sky(day(1).add(Duration(days: n)));
      for (var i = 1; i < sky.length; i++) {
        expect(sky[i].from, greaterThanOrEqualTo(sky[i - 1].to));
      }
    }
  });

  test('in English', () {
    final fast = _sky(day(2), language: 'en')[3];
    expect(fast.heading, 'Iftar in');
    expect(fast.footer, matches(RegExp(r'^Maghrib \d+:\d\d PM$')));
    expect(fast.caption, '2 Ramadan');
  });
}
