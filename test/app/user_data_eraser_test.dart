import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/review_coordinator.dart';
import 'package:mynewapp/app/user_data_eraser.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/database/schema.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/features/app_review/domain/review_state.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/domain/settings_repository.dart';
import 'package:mynewapp/features/tips/data/prefs_tip_store.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/greeting_fakes.dart';
import '../support/prayer_fakes.dart';
import '../support/review_fakes.dart';

class _Settings implements SettingsRepository {
  AppSettings saved = const AppSettings(theme: ThemePreference.dark);
  Object? fail;

  @override
  Future<AppSettings> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async {
    if (fail != null) throw fail!;
    saved = settings;
  }
}

class _Cache extends InMemoryResponseCache {
  int clears = 0;
  Object? fail;

  @override
  Future<void> clear() async {
    clears++;
    if (fail != null) throw fail!;
    await super.clear();
  }
}

void _fill(UserDatabase database) {
  final db = database.db;
  db.execute("INSERT INTO app_meta (key, value) VALUES ('created', 'x')");
  db.execute(
    "INSERT INTO prayer_log (day, prayer) VALUES ('2026-10-09', 'fajr')",
  );
  db.execute(
    'INSERT INTO tasbeeh_counter (id, count, target) VALUES (1, 40, 33)',
  );
  db.execute("INSERT INTO favorites (hadith_id, added_at) VALUES ('100', 1)");
  db.execute('INSERT INTO qada (id, owed, updated_at) VALUES (1, 5, 1)');
  db.execute("INSERT INTO qada_log (day, delta) VALUES ('2026-10-09', 1)");
  db.execute(
    "INSERT INTO bag_habit (habit, enabled, updated_at) VALUES ('wird', 1, 1)",
  );
  db.execute("INSERT INTO bag_log (day, habit) VALUES ('2026-10-09', 'wird')");
  db.execute(
    "INSERT INTO khatma (id, name, template, start_day, end_day, by_prayer, is_active, created_at, updated_at) VALUES ('k', 'x', 'days', '2026-10-09', '2026-11-09', 0, 1, 1, 1)",
  );
  db.execute(
    "INSERT INTO khatma_page (khatma_id, page, read_day) VALUES ('k', 1, '2026-10-09')",
  );
}

int _rows(UserDatabase database, String table) =>
    database.db.select('SELECT COUNT(*) AS n FROM $table').first['n'] as int;

void main() {
  group('clearing the user tables', () {
    test('empties every user table and keeps the database metadata', () {
      final database = UserDatabase.inMemory();
      _fill(database);
      database.clearUserTables();
      for (final table in [
        'prayer_log',
        'tasbeeh_counter',
        'favorites',
        'qada',
        'qada_log',
        'bag_habit',
        'bag_log',
        'khatma',
        'khatma_page',
      ]) {
        expect(_rows(database, table), 0, reason: table);
      }
      expect(_rows(database, 'app_meta'), 1);
      expect(
        database.db.select('PRAGMA user_version').first.values.first,
        userDatabaseMigrations.length,
      );
      database.close();
    });

    test('covers every table the schema creates, including future ones', () {
      final database = UserDatabase.inMemory();
      final tables = database.db
          .select(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .map((r) => r['name'] as String)
          .toSet();
      // If a migration adds a table, it is cleared too; this list only documents today's.
      expect(tables, {
        'app_meta',
        'prayer_log',
        'tasbeeh_counter',
        'favorites',
        'quran_last_read',
        'quran_bookmarks',
        'qada',
        'qada_log',
        'bag_habit',
        'bag_log',
        'khatma',
        'khatma_page',
      });
      database.close();
    });
  });

  group('UserDataEraser', () {
    late UserDatabase database;
    late PrayerFixture prayer;
    late _Settings settings;
    late _Cache cache;

    setUp(() async {
      database = UserDatabase.inMemory();
      _fill(database);
      final cairo = realCityCatalog().cities.firstWhere(
        (c) => c.nameEn == 'Cairo',
      );
      prayer = PrayerFixture(
        now: DateTime.utc(2026, 10, 9, 10),
        saved: PrayerPreferences()
            .withLocation(cairo.toLocation('ar'))
            .withReminders(ReminderSettings(enabled: true)),
        permissions: {AppPermission.notifications: PermissionState.granted},
      );
      settings = _Settings();
      cache = _Cache();
    });

    tearDown(() => database.close());

    UserDataEraser eraser() => UserDataEraser(
      settings: settings,
      cache: cache,
      userData: database,
      prayer: prayer.services,
    );

    test('removes everything and reports success', () async {
      expect(await eraser().eraseAll(), isTrue);
      expect((await prayer.preferences.load()).location, isNull);
      expect(_rows(database, 'prayer_log'), 0);
      expect(_rows(database, 'tasbeeh_counter'), 0);
      expect(_rows(database, 'favorites'), 0);
      expect(_rows(database, 'qada'), 0);
      expect(_rows(database, 'qada_log'), 0);
      expect(_rows(database, 'bag_habit'), 0);
      expect(_rows(database, 'bag_log'), 0);
      expect(cache.clears, 1);
      expect(settings.saved, AppSettings.firstLaunch);
    });

    test(
      'forgets the rating memory too, and starts it again from now',
      () async {
        final store = InMemoryReviewStore(
          ReviewState(
            firstSeen: DateTime.utc(2026, 1, 1),
            actions: 30,
            pendingAction: true,
            requests: [
              ReviewRequest(at: DateTime.utc(2026, 5, 1), version: '1.0.0+1'),
            ],
          ),
        );
        final review = ReviewCoordinator(
          store: store,
          gateway: FakeReviewGateway(),
          versions: FakeAppVersion(),
        );
        final erase = UserDataEraser(
          settings: settings,
          cache: cache,
          userData: database,
          prayer: prayer.services,
          review: review,
        );
        expect(await erase.eraseAll(), isTrue);
        expect(store.clears, 1);
        final state = await review.state;
        expect(state.actions, 0);
        expect(state.requests, isEmpty);
        expect(state.pendingAction, isFalse);
        expect(state.firstSeen, isNot(DateTime.utc(2026, 1, 1)));
      },
    );

    test('a failure in the rating memory does not stop the rest', () async {
      final review = _FailingReview();
      final erase = UserDataEraser(
        settings: settings,
        cache: cache,
        userData: database,
        review: review,
      );
      expect(await erase.eraseAll(), isFalse);
      expect(_rows(database, 'favorites'), 0);
      expect(_rows(database, 'qada'), 0);
      expect(_rows(database, 'qada_log'), 0);
      expect(_rows(database, 'bag_habit'), 0);
      expect(_rows(database, 'bag_log'), 0);
      expect(cache.clears, 1);
    });

    test('cancels every scheduled reminder', () async {
      await prayer.services.reminders.reconcile();
      expect(prayer.notifications.held, isNotEmpty);
      await eraser().eraseAll();
      expect(prayer.notifications.held, isEmpty);
      // And nothing comes back on the next start, because the place is gone.
      await prayer.services.reminders.reconcile();
      expect(prayer.notifications.held, isEmpty);
    });

    test('keeps going after a failed step and reports it', () async {
      cache.fail = StateError('disk');
      expect(await eraser().eraseAll(), isFalse);
      // The steps after the failing one still ran.
      expect(settings.saved, AppSettings.firstLaunch);
      expect(_rows(database, 'favorites'), 0);
    });

    test('forgets the weekly make-up fasts reminder choice', () async {
      final store = _QadaStore()..value = true;
      final ok = await UserDataEraser(
        settings: settings,
        cache: cache,
        qadaReminder: store,
      ).eraseAll();
      expect(ok, isTrue);
      expect(store.value, isFalse);
    });

    test('forgets the name greeting cards are signed with', () async {
      final store = FakeGreetingStore(const GreetingChoice(from: 'Mariam'));
      await UserDataEraser(
        settings: settings,
        cache: cache,
        greeting: store,
      ).eraseAll();
      expect(store.choice.from, isEmpty);
    });

    test('forgets which tips were shown', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PrefsTipStore(await SharedPreferences.getInstance());
      await store.markSeen(Tip.values);
      await UserDataEraser(
        settings: settings,
        cache: cache,
        tips: store,
      ).eraseAll();
      expect(Tip.values.any(store.isSeen), isFalse);
    });

    test('works without the user database or the prayer section', () async {
      final result = await UserDataEraser(
        settings: settings,
        cache: cache,
      ).eraseAll();
      expect(result, isTrue);
      expect(settings.saved, AppSettings.firstLaunch);
    });
  });
}

class _QadaStore implements QadaReminderStore {
  bool value = false;

  @override
  Future<bool> load() async => value;

  @override
  Future<void> save({required bool on}) async => value = on;

  @override
  Future<void> clear() async => value = false;
}

class _FailingReview extends ReviewCoordinator {
  _FailingReview()
    : super(
        store: InMemoryReviewStore(),
        gateway: FakeReviewGateway(),
        versions: FakeAppVersion(),
      );

  @override
  Future<void> forget() async => throw StateError('cannot clear');
}
