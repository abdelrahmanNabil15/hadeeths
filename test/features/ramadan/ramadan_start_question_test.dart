import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/prayer_times/data/hijri_core_converter.dart';
import 'package:mynewapp/features/prayer_times/data/prayer_preferences_repository_impl.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_start_question.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1 Ramadan 1448 is 8 February 2027.
RamadanSeason _season([HijriSettings? settings]) => RamadanCalendar(
  converter: const HijriCoreConverter(),
  settings: settings ?? HijriSettings(),
).seasonOf(1448)!;

RamadanStartQuestion? _ask(int day, int hour, {HijriSettings? settings}) {
  final s = settings ?? HijriSettings();
  return RamadanStartQuestion.at(
    season: _season(s),
    settings: s,
    today: DateTime.utc(2027, 2, day),
    maghrib: DateTime.utc(2027, 2, day, 18),
    now: DateTime.utc(2027, 2, day, hour),
  );
}

void main() {
  test('asked from Maghrib on the eve to the end of the second day', () {
    expect(_ask(6, 20), isNull);
    expect(_ask(7, 17), isNull);
    expect(_ask(7, 18), isNotNull);
    expect(_ask(8, 9), isNotNull);
    expect(_ask(9, 23), isNotNull);
    expect(_ask(10, 1), isNull);
  });

  test('offers the calendar day and the ones around it', () {
    expect([for (final d in _ask(8, 9)!.days) d.day], [7, 8, 9]);
  });

  test('every answer moves Ramadan to the day chosen, and is asked once', () {
    for (final adjustment in [-2, -1, 0, 1, 2]) {
      final from = HijriSettings(adjustmentDays: adjustment);
      final question = RamadanStartQuestion(
        season: _season(from),
        settings: from,
      );
      expect(question.days, contains(question.season.start));
      expect(question.days.length, adjustment.abs() == 2 ? 2 : 3);
      for (final day in question.days) {
        final answered = question.answer(day);
        expect(_season(answered).start, day, reason: '$adjustment $day');
        expect(answered.confirmedRamadan, 1448);
        expect(
          _ask(day.day, 9, settings: answered),
          isNull,
          reason: '$adjustment $day',
        );
      }
    }
  });

  test('a year confirmed before does not silence the next', () {
    expect(
      _ask(8, 9, settings: HijriSettings(confirmedRamadan: 1447)),
      isNotNull,
    );
  });

  test('the answer is still there after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = PrayerPreferencesRepositoryImpl(
      await SharedPreferences.getInstance(),
    );
    expect((await repository.load()).hijri.confirmedRamadan, isNull);
    final answered = _ask(8, 9)!.answer(DateTime.utc(2027, 2, 9));
    await repository.save(PrayerPreferences().withHijri(answered));
    expect((await repository.load()).hijri, answered);
  });
}
