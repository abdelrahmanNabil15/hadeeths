import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/ramadan_wiring.dart';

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
}
