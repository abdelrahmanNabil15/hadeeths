import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';
import '../support/tracker_fakes.dart';

/// Ramadan 1448 starts on 8 February 2027, so the preparation on 5 January.
Future<PrayerFixture> _open(WidgetTester tester, DateTime day) async {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final database = UserDatabase.inMemory();
  addTearDown(database.close);
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  final fixture = PrayerFixture(
    now: day,
    saved: PrayerPreferences().withLocation(cairo.toLocation('ar')),
  );
  await pumpApp(
    tester,
    FakeBackend(),
    features: const FeatureFlags(prayer: true, ramadanPrep: true),
    prayer: fixture.services,
    prayerLog: InMemoryPrayerLog(),
    bag: SqliteBagRepository(database.db, clock: fixture.clock),
    qada: SqliteQadaRepository(database.db, clock: fixture.clock),
  );
  return fixture;
}

Future<void> _more(WidgetTester tester) async {
  await tester.tap(find.text('المزيد').last);
  await tester.pumpAndSettle();
}

final _prep = find.text('تجهيزات رمضان');
final _qada = find.text('قضاء الصيام');
final _imsakiya = find.text('الإمساكية');

void main() {
  for (final (name, day, preparing, fasting) in [
    ('long before', DateTime.utc(2026, 12, 26, 10), false, false),
    ('the day before it starts', DateTime.utc(2027, 1, 4, 10), false, false),
    ('its first day', DateTime.utc(2027, 1, 5, 10), true, false),
    ('in Shaban', DateTime.utc(2027, 1, 20, 10), true, false),
    ('the day before', DateTime.utc(2027, 2, 7, 10), true, false),
    ('1 Ramadan', DateTime.utc(2027, 2, 8, 10), false, true),
    ('the last of Ramadan', DateTime.utc(2027, 3, 8, 10), false, true),
    ('Eid', DateTime.utc(2027, 3, 10, 10), false, false),
    ('spring', DateTime.utc(2027, 5, 1, 10), false, false),
  ]) {
    testWidgets('$name: what Home and More list', (tester) async {
      await _open(tester, day);
      expect(_prep, preparing ? findsOneWidget : findsNothing);
      await _more(tester);
      expect(_prep, preparing ? findsOneWidget : findsNothing);
      expect(_imsakiya, fasting ? findsOneWidget : findsNothing);
      expect(_qada, findsOneWidget);
    });
  }

  testWidgets('it leaves when Ramadan starts while the app is open', (
    tester,
  ) async {
    final fixture = await _open(tester, DateTime.utc(2027, 2, 7, 10));
    expect(_prep, findsOneWidget);
    fixture.clock.advance(const Duration(days: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(_prep, findsNothing);
    await _more(tester);
    expect(_prep, findsNothing);
    expect(_imsakiya, findsOneWidget);
  });

  testWidgets('the qada counter opens from More', (tester) async {
    await _open(tester, DateTime.utc(2026, 12, 26, 10));
    await _more(tester);
    await tester.tap(_qada);
    await tester.pumpAndSettle();
    expect(find.text('كم يومًا عليك؟'), findsOneWidget);
  });
}
