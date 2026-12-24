import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';

void main() {
  test('every reciter of the source has a name in both languages', () {
    // As its list gave them on 2026-12-24.
    for (final name in [
      'AbdulBaset AbdulSamad',
      'Abdur-Rahman as-Sudais',
      'Abu Bakr al-Shatri',
      'Hani ar-Rifai',
      'Mahmoud Khalil Al-Husary',
      'Mishari Rashid al-`Afasy',
      'Mohamed Siddiq al-Minshawi',
      'Sa`ud ash-Shuraym',
      'Mohamed al-Tablawi',
    ]) {
      expect(
        ReciterNames.arabic(name),
        matches(RegExp('^[\u0600-\u06FF ]+\$')),
      );
      expect(ReciterNames.latin(name), matches(RegExp(r'^[A-Za-z -]+$')));
    }
    expect(
      ReciterNames.arabic('Mishari Rashid al-`Afasy'),
      'مشاري راشد العفاسي',
    );
  });

  test('one it does not know keeps the name the source gave', () {
    expect(ReciterNames.arabic('Someone New'), 'Someone New');
    expect(ReciterNames.latin('Someone New'), 'Someone New');
  });

  test('the seal has the letter of the family name', () {
    expect(ReciterNames.initial('Mahmoud Khalil Al-Husary'), 'ح');
    expect(ReciterNames.initial('AbdulBaset AbdulSamad'), 'ص');
    expect(ReciterNames.initial('Someone New'), 'N');
  });
}
