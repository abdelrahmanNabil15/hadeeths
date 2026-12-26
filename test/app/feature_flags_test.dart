import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';

void main() {
  test('Ramadan flags are off by default', () {
    const flags = FeatureFlags();
    expect(flags.khatma, isFalse);
    expect(flags.ramadanMode, isFalse);
    expect(flags.ramadanPrep, isFalse);
  });

  test('all() switches the Ramadan flags on', () {
    const flags = FeatureFlags.all();
    expect(flags.khatma, isTrue);
    expect(flags.ramadanMode, isTrue);
    expect(flags.ramadanPrep, isTrue);
  });

  test('store() has the khatma and Ramadan mode, and not what waits', () {
    const flags = FeatureFlags.store();
    expect(flags.khatma, isTrue);
    expect(flags.ramadanMode, isTrue);
    expect(flags.ramadanPrep, isFalse);
    // Until a scholar has reviewed them.
    expect(flags.quranRiwayat, isFalse);
  });
}
