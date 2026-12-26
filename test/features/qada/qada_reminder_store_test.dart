import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/qada/data/prefs_qada_reminder_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PrefsQadaReminderStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = PrefsQadaReminderStore(await SharedPreferences.getInstance());
  });

  test('off until switched on', () async {
    expect(await store.load(), isFalse);
  });

  test('remembers the choice and forgets it on clear', () async {
    await store.save(on: true);
    expect(await store.load(), isTrue);
    await store.clear();
    expect(await store.load(), isFalse);
  });
}
