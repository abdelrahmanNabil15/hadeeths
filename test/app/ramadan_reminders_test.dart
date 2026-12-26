import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/notifications/notification_gateway.dart';
import 'package:mynewapp/core/notifications/notification_sync.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/ramadan_reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/salawat_settings.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/reminders_cubit.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/result_helpers.dart';
import '../support/test_app.dart';

/// 1 Ramadan 1448 is 8 February 2027 and Eid is 9 March; Cairo is UTC+2.
DateTime _cairo(int month, int day, int hour, [int minute = 0]) =>
    DateTime.utc(2027, month, day, hour - 2, minute);

final _both = RamadanReminderSettings(iftar: true, suhoor: true);

PrayerFixture _fixture(
  DateTime now, {
  RamadanReminderSettings? ramadan,
  ReminderSettings? reminders,
  bool offered = true,
  bool place = true,
  int adjustment = 0,
  AppSettings app = const AppSettings(),
  Map<AppPermission, PermissionState>? permissions,
}) {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  var saved = PrayerPreferences()
      .withReminders(
        (reminders ?? ReminderSettings()).copyWith(ramadan: ramadan ?? _both),
      )
      .withHijri(HijriSettings(adjustmentDays: adjustment));
  if (place) saved = saved.withLocation(cairo.toLocation('ar'));
  return PrayerFixture(
    now: now,
    saved: saved,
    ramadan: offered,
    appSettings: app,
    permissions: permissions,
  );
}

/// The Ramadan reminders held by the system: key, local day of the month and content.
List<({String key, DateTime at, NotificationContent content})> _held(
  PrayerFixture f,
) => [
  for (final h in f.notifications.sorted)
    if (NotificationPayload.decode(PendingEntry(id: h.id, payload: h.payload))
        case final n? when n.kind.name == 'ramadan')
      (
        key: n.key,
        at: h.fireAt.add(const Duration(hours: 2)),
        content: h.content,
      ),
];

void main() {
  group('planning', () {
    test('two a day in Ramadan, in the words of the countdown', () async {
      final f = _fixture(_cairo(2, 19, 13));
      final status = await f.services.reminders.reconcile();
      final held = _held(f);
      expect(status.scheduled, held.length);
      expect(held.first.key, 'iftar');
      expect(held[1].key, 'suhoor');
      expect(held.where((h) => h.at.day == 20), hasLength(2));
      expect(held.first.content.title, 'الإفطار بعد 10 دقائق');
      expect(held.first.content.body, matches(r'^المغرب 5:4\d م$'));
      expect(held[1].content.title, 'ينتهي السحور بعد 45 دقيقة');
      expect(held[1].content.body, matches(r'^الفجر 5:0\d ص$'));
    });

    test('at the promised minutes before the time itself', () async {
      final f = _fixture(
        _cairo(2, 19, 1),
        ramadan: RamadanReminderSettings(
          iftar: true,
          suhoor: true,
          suhoorMinutes: 90,
        ),
      );
      await f.services.reminders.reconcile();
      final day = f.services.calculator.calculate(
        location: f.preferences.stored.location!.point,
        date: DateTime.utc(2027, 2, 19),
        settings: f.preferences.stored.settings,
      );
      final times = day.value;
      final held = _held(f);
      const cairo = Duration(hours: 2);
      expect(
        held[0].at,
        times[Prayer.fajr].subtract(const Duration(minutes: 90)).add(cairo),
      );
      expect(
        held[1].at,
        times[Prayer.maghrib].subtract(const Duration(minutes: 10)).add(cairo),
      );
      expect(held[0].content.title, 'ينتهي السحور بعد ساعة و30 دقيقة');
    });

    test('in English', () async {
      final f = _fixture(
        _cairo(2, 19, 13),
        app: const AppSettings(language: AppLanguage.english),
      );
      await f.services.reminders.reconcile();
      expect(_held(f).first.content.title, 'Iftar in 10 minutes');
      expect(_held(f).first.content.body, matches(r'^Maghrib 5:4\d PM$'));
      expect(_held(f)[1].content.title, 'Suhoor ends in 45 minutes');
    });

    test('from the suhoor of the first day, not before', () async {
      final f = _fixture(_cairo(2, 6, 13));
      await f.services.reminders.reconcile();
      expect(_held(f).first.key, 'suhoor');
      expect(_held(f).first.at.day, 8);
    });

    test('until the last iftar, and nothing on Eid', () async {
      final f = _fixture(_cairo(3, 7, 13));
      await f.services.reminders.reconcile();
      expect(
        [for (final h in _held(f)) (h.key, h.at.day)],
        [('iftar', 7), ('suhoor', 8), ('iftar', 8)],
      );
    });

    test('nothing outside Ramadan', () async {
      final f = _fixture(DateTime.utc(2026, 12, 24, 10));
      await f.services.reminders.reconcile();
      expect(f.notifications.held, isEmpty);
    });

    test('the Hijri correction moves the first day', () async {
      final f = _fixture(_cairo(2, 6, 13), adjustment: 1);
      await f.services.reminders.reconcile();
      expect(_held(f).first.at.day, 7);
    });

    test('off by default, and one alone can be on', () async {
      final off = _fixture(
        _cairo(2, 19, 13),
        ramadan: RamadanReminderSettings(),
      );
      await off.services.reminders.reconcile();
      expect(off.notifications.held, isEmpty);
      final one = _fixture(
        _cairo(2, 19, 13),
        ramadan: RamadanReminderSettings(iftar: true),
      );
      await one.services.reminders.reconcile();
      expect({for (final h in _held(one)) h.key}, {'iftar'});
    });

    test('nothing when the mode is not offered', () async {
      final f = _fixture(_cairo(2, 19, 13), offered: false);
      await f.services.reminders.reconcile();
      expect(f.notifications.held, isEmpty);
    });

    test('needs a place', () async {
      final f = _fixture(_cairo(2, 19, 13), place: false);
      final status = await f.services.reminders.reconcile();
      expect(status.needsPlace, isTrue);
      expect(f.notifications.held, isEmpty);
    });

    test('quiet hours do not hold back the suhoor reminder', () async {
      final f = _fixture(
        _cairo(2, 19, 13),
        reminders: ReminderSettings(quietEnabled: true, quietForPrayers: true),
      );
      await f.services.reminders.reconcile();
      final suhoor = _held(f).firstWhere((h) => h.key == 'suhoor');
      expect(suhoor.content.sound, NotificationSound.system);
    });

    test('silent reminders are silent here too', () async {
      final f = _fixture(
        _cairo(2, 19, 13),
        reminders: ReminderSettings(sound: NotificationSound.silent),
      );
      await f.services.reminders.reconcile();
      expect(_held(f).first.content.sound, NotificationSound.silent);
    });

    test('a second run changes nothing; other minutes re-plan', () async {
      final f = _fixture(_cairo(2, 19, 13));
      await f.services.reminders.reconcile();
      final before = [for (final h in _held(f)) h.at];
      await f.services.reminders.reconcile();
      expect([for (final h in _held(f)) h.at], before);
      f.preferences.stored = f.preferences.stored.withReminders(
        f.preferences.stored.reminders.copyWith(
          ramadan: _both.copyWith(suhoorMinutes: 60),
        ),
      );
      await f.services.reminders.reconcile();
      expect(_held(f)[1].content.title, 'ينتهي السحور بعد ساعة');
    });

    test(
      'with everything on: within 60, and no prayer is pushed out',
      () async {
        Future<PrayerFixture> run(RamadanReminderSettings ramadan) async {
          final f = _fixture(
            _cairo(2, 19, 1),
            ramadan: ramadan,
            reminders: ReminderSettings(
              enabled: true,
              wakeUp: true,
              prayers: Prayer.values.toSet(),
              salawat: SalawatSettings(enabled: true, intervalMinutes: 60),
            ),
          );
          await f.services.reminders.reconcile();
          return f;
        }

        final without = await run(RamadanReminderSettings());
        final all = await run(_both);
        expect(all.notifications.held.length, lessThanOrEqualTo(60));
        expect(_held(all), isNotEmpty);
        expect(
          (await all.services.reminders.status()).scheduledPrayers,
          (await without.services.reminders.status()).scheduledPrayers,
        );
      },
    );
  });

  group('switching on', () {
    Future<(PrayerFixture, RemindersCubit)> cubit({
      bool place = true,
      Map<AppPermission, PermissionState>? permissions,
    }) async {
      final f = _fixture(
        _cairo(2, 19, 13),
        ramadan: RamadanReminderSettings(),
        place: place,
        permissions: permissions,
      );
      final prayer = PrayerCubit(f.services);
      addTearDown(prayer.close);
      await prayer.load();
      final reminders = RemindersCubit(prayer: prayer, services: f.services);
      addTearDown(reminders.close);
      return (f, reminders);
    }

    test('without a place it stays off and says why', () async {
      final (f, c) = await cubit(place: false);
      await c.setRamadan(_both, explain: () async => true);
      expect(c.state.problem, ReminderProblem.needsPlace);
      expect(f.preferences.stored.reminders.ramadan.active, isFalse);
    });

    test('declining the explanation leaves it off', () async {
      final (f, c) = await cubit(
        permissions: {AppPermission.notifications: PermissionState.denied},
      );
      await c.setRamadan(_both, explain: () async => false);
      expect(c.state.problem, ReminderProblem.declined);
      expect(f.preferences.stored.reminders.ramadan.active, isFalse);
    });
  });

  group('the page', () {
    Future<void> open(
      WidgetTester tester,
      PrayerFixture f, {
      String locale = 'ar',
      double textScale = 1,
    }) async {
      tester.view.physicalSize = const Size(360, 3200);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        FakeBackend(),
        locale: locale,
        features: const FeatureFlags(prayer: true, ramadanMode: true),
        prayer: f.services,
      );
      final ar = locale == 'ar';
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(ar ? 'الصلاة' : 'Prayer'),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(ar ? 'التذكيرات' : 'Reminders'));
      await tapVisible(
        tester,
        find.text(ar ? 'تذكيرات رمضان' : 'Ramadan reminders'),
      );
    }

    Finder toggle(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == 'SettingsSwitchRow',
      ),
    );
    bool isOn(WidgetTester tester, String label) => tester
        .widget<AppSwitch>(
          find.descendant(of: toggle(label), matching: find.byType(AppSwitch)),
        )
        .value;

    testWidgets('both start off; the times show once suhoor is on', (
      tester,
    ) async {
      final f = _fixture(
        _cairo(2, 19, 13),
        ramadan: RamadanReminderSettings(),
        permissions: {AppPermission.notifications: PermissionState.granted},
      );
      await open(tester, f);
      expect(isOn(tester, 'قبل الإفطار'), isFalse);
      expect(isOn(tester, 'قبل نهاية السحور'), isFalse);
      expect(find.text('٣٠ دقيقة'), findsNothing);

      await tapVisible(tester, find.text('قبل الإفطار'));
      expect(isOn(tester, 'قبل الإفطار'), isTrue);
      expect({for (final h in _held(f)) h.key}, {'iftar'});

      await tapVisible(tester, find.text('قبل نهاية السحور'));
      await tapVisible(tester, find.text('٣٠ دقيقة'));
      expect(f.preferences.stored.reminders.ramadan.suhoorMinutes, 30);
      expect(
        _held(f).firstWhere((h) => h.key == 'suhoor').content.title,
        'ينتهي السحور بعد 30 دقيقة',
      );
      // The prayer reminders were off and stay off.
      expect(f.preferences.stored.reminders.enabled, isFalse);
    });

    for (final locale in ['ar', 'en']) {
      testWidgets('200% text fits: $locale', (tester) async {
        await open(
          tester,
          _fixture(_cairo(2, 19, 13)),
          locale: locale,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
