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

  test('a debug build has every feature on without a dart-define', () {
    // Tests run in debug mode; the constants are canonical, so this is the same object.
    expect(FeatureFlags.fromEnvironment(), same(const FeatureFlags.all()));
  });

  test('store() has the Ramadan features, and not what waits', () {
    const flags = FeatureFlags.store();
    expect(flags.khatma, isTrue);
    expect(flags.ramadanMode, isTrue);
    expect(flags.ramadanPrep, isTrue);
    // Until a scholar has reviewed them.
    expect(flags.quranRiwayat, isFalse);
  });

  test('verse films wait for the owner to try them on a phone', () {
    expect(const FeatureFlags().verseVideos, isFalse);
    expect(const FeatureFlags.all().verseVideos, isTrue);
    expect(const FeatureFlags.store().verseVideos, isFalse);
  });
}
