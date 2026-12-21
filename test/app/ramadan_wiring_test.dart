import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/ramadan_wiring.dart';

void main() {
  test('without the prayer section it still counts to Ramadan 1448', () async {
    final days = await nextRamadanDaysFor(null)(DateTime(2027, 2, 1));
    expect(days, 7);
  });

  test(
    'ramadanCalendar uses the default Hijri choices without prayer',
    () async {
      final calendar = await ramadanCalendar(null);
      expect(calendar.seasonOf(1448)!.start, DateTime.utc(2027, 2, 8));
    },
  );
}
