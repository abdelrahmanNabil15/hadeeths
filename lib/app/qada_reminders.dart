import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/qada/data/prefs_qada_reminder_store.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether a weekly make-up fasts reminder should be planned: the user switched it on and there is
/// still something owed. Read by the reminder coordinator each time it plans.
Future<bool> qadaReminderWanted(
  QadaReminderStore store,
  QadaRepository repository,
) async {
  if (!await store.load()) return false;
  return ((await repository.load())?.owed ?? 0) > 0;
}

/// [qadaReminderWanted] over the real storage, for the reminder coordinator; null without the user
/// database (there is then nothing owed to remind about).
Future<bool> Function()? qadaReminderWantedFor({
  required SharedPreferences preferences,
  required UserDatabase? userData,
}) {
  if (userData == null) return null;
  final store = PrefsQadaReminderStore(preferences);
  final repository = SqliteQadaRepository(userData.db);
  return () => qadaReminderWanted(store, repository);
}

/// The weekly reminder through the app's one reminder service (the same permission step and the
/// same planner as the prayer reminders).
class SystemQadaReminders implements QadaReminders {
  SystemQadaReminders({required this.store, required this.services});

  final QadaReminderStore store;
  final PrayerServices services;

  @override
  Future<bool> isOn() => store.load();

  @override
  Future<QadaReminderOutcome> setOn(
    bool on, {
    required Future<bool> Function() explain,
  }) async {
    if (on) {
      final outcome = await services.permissions.ensure(
        AppPermission.notifications,
        explain: explain,
      );
      if (outcome != PermissionOutcome.granted) {
        return switch (outcome) {
          PermissionOutcome.declinedExplanation => QadaReminderOutcome.declined,
          PermissionOutcome.denied => QadaReminderOutcome.denied,
          PermissionOutcome.needsSettings => QadaReminderOutcome.needsSettings,
          _ => QadaReminderOutcome.unavailable,
        };
      }
    }
    await store.save(on: on);
    await services.reminders.reconcile();
    return QadaReminderOutcome.done;
  }

  @override
  Future<void> refresh() async {
    try {
      await services.reminders.reconcile();
    } on Object {
      // The reminders are rebuilt the next time the app opens.
    }
  }

  @override
  Future<void> openSettings() async {
    await services.locationSetup.openAppSettings();
  }
}
