import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/ramadan_wiring.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';

import '../support/prayer_fakes.dart';

void main() {
  test('without the prayer section it still counts to Ramadan 1448', () async {
    final days = await nextRamadanDaysFor(null)(DateTime(2027, 2, 1));
    expect(days, 7);
  });

  test('the preparation set counts to Ramadan, except in it and Eid', () async {
    final facts = ramadanFactsFor(null);
    final coming = comingRamadanDaysFor(null);
    // Ramadan 1448 is 8 February to 9 March 2027, and the decor ends on the third day of Eid.
    final season = (await ramadanCalendar(null)).seasonOf(1448)!;
    for (
      var day = DateTime.utc(2026, 12, 26);
      day.isBefore(DateTime.utc(2028, 1, 1));
      day = day.add(const Duration(days: 1))
    ) {
      final days = (await facts(day)).daysToRamadan;
      expect(await coming(day), days);
      final during =
          !day.isBefore(season.start) && day.isBefore(season.atmosphereEnd);
      expect(days, during ? isNull : inInclusiveRange(1, 360), reason: '$day');
    }
    expect((await facts(DateTime.utc(2027, 2, 7))).daysToRamadan, 1);
  });

  test(
    'ramadanCalendar uses the default Hijri choices without prayer',
    () async {
      final calendar = await ramadanCalendar(null);
      expect(calendar.seasonOf(1448)!.start, DateTime.utc(2027, 2, 8));
    },
  );

  test('knows the occasion of a day, by the user\'s own calendar', () async {
    Future<OccasionDay> on(DateTime day, {int correction = 0}) =>
        occasionDayFor(
          PrayerFixture(
            now: day.add(const Duration(hours: 9)),
            saved: PrayerPreferences(
              hijri: HijriSettings(adjustmentDays: correction),
            ),
          ).services,
        )();
    // Ramadan 1448 begins on 8 February 2027.
    final before = await on(DateTime.utc(2027, 1, 1));
    expect(before, const OccasionDay(daysToRamadan: 38, friday: true));
    expect(
      (await on(DateTime.utc(2027, 1, 1), correction: 1)).daysToRamadan,
      37,
    );
    final first = await on(DateTime.utc(2027, 2, 8));
    expect(
      (first.inRamadan, first.inLastTen, first.countdown),
      (true, false, null),
    );
    expect((await on(DateTime.utc(2027, 2, 26))).inLastTen, isFalse);
    expect((await on(DateTime.utc(2027, 2, 27))).inLastTen, isTrue);
    final season = (await ramadanCalendar(null)).seasonOf(1448)!;
    expect((await on(season.eid)).eid, isTrue);
  });
}
