import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_day.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_moment.dart';

final _season = RamadanSeason(
  hijriYear: 1448,
  start: DateTime.utc(2027, 2, 8),
  eid: DateTime.utc(2027, 3, 10),
);

/// A day with Fajr at 5:00 and Maghrib at 17:30, every day.
PrayerDay _day(DateTime date) {
  DateTime at(int h, [int m = 0]) => date.add(Duration(hours: h, minutes: m));
  return PrayerDay(
    date: date,
    times: {
      Prayer.fajr: at(5),
      Prayer.sunrise: at(6, 30),
      Prayer.dhuhr: at(12),
      Prayer.asr: at(15),
      Prayer.maghrib: at(17, 30),
      Prayer.isha: at(19),
    },
    previousIsha: at(-5),
    nextFajr: at(29),
  );
}

RamadanMoment? _at(DateTime date, int hour, [int minute = 0]) =>
    RamadanMoment.at(
      season: _season,
      day: _day(date),
      now: date.add(Duration(hours: hour, minutes: minute)),
    );

void main() {
  final first = _season.start;
  final eve = first.subtract(const Duration(days: 1));
  final last = _season.eid.subtract(const Duration(days: 1));

  test('a day of Ramadan: suhoor, fasting, iftar, then the next suhoor', () {
    expect(
      _at(first, 4, 59),
      RamadanMoment(
        phase: RamadanPhase.night,
        fast: 1,
        until: _day(first)[Prayer.fajr],
      ),
    );
    final fasting = RamadanMoment(
      phase: RamadanPhase.fasting,
      fast: 1,
      until: _day(first)[Prayer.maghrib],
    );
    expect(_at(first, 5), fasting, reason: 'from the very moment of Fajr');
    expect(_at(first, 17, 29), fasting);
    expect(
      _at(first, 17, 30),
      RamadanMoment(
        phase: RamadanPhase.iftar,
        fast: 1,
        until: first.add(const Duration(hours: 17, minutes: 55)),
      ),
    );
    final night = RamadanMoment(
      phase: RamadanPhase.night,
      fast: 2,
      until: _day(first).nextFajr,
    );
    expect(_at(first, 17, 55), night);
    expect(_at(first, 26), night, reason: 'after midnight, same prayer day');
  });

  test('the night before 1 Ramadan has its suhoor, with no iftar', () {
    expect(_at(eve, 17, 29), isNull);
    final night = _at(eve, 17, 30)!;
    expect(night.phase, RamadanPhase.night);
    expect(night.fast, 1);
    expect(_at(eve, 4), isNull);
  });

  test('the last night, before Eid, is an ordinary one', () {
    expect(_at(last, 17, 40)!.phase, RamadanPhase.iftar);
    expect(_at(last, 18), isNull);
    expect(_at(_season.eid, 4), isNull);
    expect(_at(_season.eid, 12), isNull);
  });

  test('past the end of the given day there is nothing to say', () {
    expect(_at(first, 29), isNull);
  });
}
