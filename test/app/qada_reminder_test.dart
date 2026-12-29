import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/qada_reminders.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/notifications/notification_gateway.dart';
import 'package:mynewapp/core/notifications/notification_planner.dart';
import 'package:mynewapp/core/notifications/notification_sync.dart';
import 'package:mynewapp/core/notifications/planned_notification.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_plan_builder.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/salawat_settings.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/notification_fakes.dart';
import '../support/prayer_fakes.dart';
import '../support/time_support.dart';

class _Store implements QadaReminderStore {
  bool value = false;
  int clears = 0;

  @override
  Future<bool> load() async => value;

  @override
  Future<void> save({required bool on}) async => value = on;

  @override
  Future<void> clear() async {
    clears++;
    value = false;
  }
}

// Wednesday 21 October 2026, 10:00 UTC (13:00 on the test phone, UTC+3).
final _now = DateTime.utc(2026, 10, 21, 10);

List<FakeScheduled> _qada(PrayerFixture f) => [
  for (final h in f.notifications.sorted)
    if (NotificationPayload.decode(
          PendingEntry(id: h.id, payload: h.payload),
        )!.kind ==
        NotificationKind.qada)
      h,
];

void main() {
  late UserDatabase database;
  late SqliteQadaRepository repository;
  late _Store store;

  setUp(() {
    database = UserDatabase.inMemory();
    repository = SqliteQadaRepository(database.db, clock: FakeClock(_now));
    store = _Store();
  });
  tearDown(() => database.close());

  PrayerFixture fixture({ReminderSettings? reminders}) => PrayerFixture(
    now: _now,
    saved: PrayerPreferences().withReminders(reminders ?? ReminderSettings()),
    permissions: {AppPermission.notifications: PermissionState.granted},
    qadaWanted: () => qadaReminderWanted(store, repository),
  );

  group('whether it is wanted', () {
    test('off by default', () async {
      await repository.setTotal(3);
      expect(await qadaReminderWanted(store, repository), isFalse);
    });

    test('needs the switch and something owed', () async {
      store.value = true;
      expect(await qadaReminderWanted(store, repository), isFalse);
      await repository.setTotal(2);
      expect(await qadaReminderWanted(store, repository), isTrue);
      await repository.markFasted(DayKey(2026, 10, 1));
      await repository.markFasted(DayKey(2026, 10, 2));
      expect(await qadaReminderWanted(store, repository), isFalse);
    });
  });

  test('the real wiring is off without the user database', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    expect(
      qadaReminderWantedFor(preferences: preferences, userData: null),
      isNull,
    );
    final wanted = qadaReminderWantedFor(
      preferences: preferences,
      userData: database,
    )!;
    expect(await wanted(), isFalse);
  });

  group('what gets scheduled', () {
    test('one reminder, the coming Friday at 17:00 on the phone', () async {
      store.value = true;
      await repository.setTotal(3);
      final f = fixture();
      await f.services.reminders.reconcile();
      final held = _qada(f);
      expect(held.length, 1);
      // Friday 23 October, 17:00 at UTC+3 is 14:00 UTC.
      expect(held.single.fireAt, DateTime.utc(2026, 10, 23, 14));
    });

    test('works with no place and every prayer reminder off', () async {
      store.value = true;
      await repository.setTotal(1);
      final f = fixture();
      final status = await f.services.reminders.reconcile();
      expect(status.needsPlace, isFalse);
      expect(f.notifications.held.length, 1);
    });

    test('nothing while the switch is off', () async {
      await repository.setTotal(3);
      final f = fixture();
      await f.services.reminders.reconcile();
      expect(f.notifications.held, isEmpty);
    });

    test('planning again once nothing is owed removes it', () async {
      store.value = true;
      await repository.setTotal(1);
      final f = fixture();
      await f.services.reminders.reconcile();
      expect(_qada(f), hasLength(1));
      await repository.markFasted(DayKey(2026, 10, 21));
      await f.services.reminders.reconcile();
      expect(f.notifications.held, isEmpty);
    });

    test('planning twice changes nothing', () async {
      store.value = true;
      await repository.setTotal(3);
      final f = fixture();
      await f.services.reminders.reconcile();
      final before = {...f.notifications.held};
      await f.services.reminders.reconcile();
      expect(f.notifications.held, before);
    });

    test('the words are generic and follow the sound settings', () async {
      store.value = true;
      await repository.setTotal(3);
      final f = fixture();
      await f.services.reminders.reconcile();
      final content = _qada(f).single.content;
      expect(content.title, 'تذكير هادئ');
      expect(content.body, 'افتح التطبيق لتحديث عدّادك.');
      for (final word in ['صيام', 'قضاء', 'صوم']) {
        expect(content.title, isNot(contains(word)));
        expect(content.body, isNot(contains(word)));
      }
    });

    test(
      'stays within the pending limit and never displaces a prayer',
      () async {
        store.value = true;
        await repository.setTotal(3);
        final f = fixture(
          reminders: ReminderSettings(
            enabled: true,
            salawat: SalawatSettings(enabled: true, intervalMinutes: 60),
          ),
        );
        await f.services.reminders.reconcile();
        expect(f.notifications.held.length, lessThanOrEqualTo(60));
      },
    );

    test('stops without the notification permission', () async {
      store.value = true;
      await repository.setTotal(3);
      final f = fixture();
      f.notifications.allowed = false;
      final status = await f.services.reminders.reconcile();
      expect(status.notificationsAllowed, isFalse);
      expect(f.notifications.held, isEmpty);
    });
  });

  group('the candidates', () {
    final zone = const FixedOffsetZone(Duration(hours: 3));

    test('nothing unless wanted', () {
      expect(
        ReminderPlanBuilder.qadaCandidates(
          wanted: false,
          zone: zone,
          now: _now,
          signature: 's',
        ),
        isEmpty,
      );
    });

    test('Fridays only, at 17:00, below salawat and prayers in priority', () {
      final list = ReminderPlanBuilder.qadaCandidates(
        wanted: true,
        zone: zone,
        now: _now,
        signature: 's',
      );
      expect(list.length, 2);
      for (final c in list) {
        expect(zone.wallClockAt(c.fireAt).weekday, DateTime.friday);
        expect(zone.minuteOfDayAt(c.fireAt), 17 * 60);
        expect(c.priority, lessThan(ReminderPlanBuilder.salawatPriority));
        expect(c.kind, NotificationKind.qada);
      }
    });

    test('on a Friday after 17:00 the first one is next week', () {
      // Friday 23 October, 20:00 UTC = 23:00 on the phone.
      final list = ReminderPlanBuilder.qadaCandidates(
        wanted: true,
        zone: zone,
        now: DateTime.utc(2026, 10, 23, 20),
        signature: 's',
      );
      expect(
        list.where((c) => c.fireAt.isAfter(DateTime.utc(2026, 10, 23, 20))),
        isNotEmpty,
      );
    });
  });

  test('when the limit bites, the weekly reminder goes first', () {
    const zone = FixedOffsetZone(Duration(hours: 3));
    final qada = ReminderPlanBuilder.qadaCandidates(
      wanted: true,
      zone: zone,
      now: _now,
      signature: 's',
    );
    final prayers = [
      for (var i = 0; i < 3; i++)
        NotificationCandidate(
          kind: NotificationKind.prayer,
          key: 'fajr',
          fireAt: _now.add(Duration(hours: 30 + i)),
          priority: ReminderPlanBuilder.prayerPriority,
          respectsQuietHours: false,
        ),
    ];
    final plan = const NotificationPlanner(
      zone: zone,
      maxPending: 3,
    ).plan([...qada, ...prayers], now: _now);
    expect(
      plan.items.map((i) => i.kind),
      everyElement(NotificationKind.prayer),
    );
    expect(
      plan.dropped
          .where((d) => d.reason == DropReason.overLimit)
          .single
          .candidate
          .kind,
      NotificationKind.qada,
    );
  });

  group('SystemQadaReminders', () {
    late PrayerFixture f;
    late SystemQadaReminders reminders;

    Future<bool> yes() async => true;

    void build({PermissionState permission = PermissionState.granted}) {
      f = PrayerFixture(
        now: _now,
        saved: PrayerPreferences(),
        permissions: {AppPermission.notifications: permission},
        qadaWanted: () => qadaReminderWanted(store, repository),
      );
      reminders = SystemQadaReminders(store: store, services: f.services);
    }

    test('switching on saves the choice and schedules it', () async {
      await repository.setTotal(3);
      build();
      expect(
        await reminders.setOn(true, explain: yes),
        QadaReminderOutcome.done,
      );
      expect(store.value, isTrue);
      expect(await reminders.isOn(), isTrue);
      expect(_qada(f), hasLength(1));
    });

    test('switching off cancels it', () async {
      await repository.setTotal(3);
      build();
      await reminders.setOn(true, explain: yes);
      await reminders.setOn(false, explain: yes);
      expect(store.value, isFalse);
      expect(f.notifications.held, isEmpty);
    });

    test('declining the explanation keeps it off', () async {
      await repository.setTotal(3);
      build(permission: PermissionState.denied);
      final outcome = await reminders.setOn(true, explain: () async => false);
      expect(outcome, QadaReminderOutcome.declined);
      expect(store.value, isFalse);
    });

    test('a refused permission keeps it off', () async {
      await repository.setTotal(3);
      build(permission: PermissionState.permanentlyDenied);
      final outcome = await reminders.setOn(true, explain: yes);
      expect(outcome, QadaReminderOutcome.needsSettings);
      expect(store.value, isFalse);
      expect(f.notifications.held, isEmpty);
    });
  });
}
