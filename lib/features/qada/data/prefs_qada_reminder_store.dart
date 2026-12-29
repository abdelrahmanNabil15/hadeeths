import 'package:mynewapp/features/qada/domain/qada_reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reminder choice in the app's preferences. Kept apart from the prayer preferences on
/// purpose: those are saved whole by whichever prayer screen is open, which could put back an
/// older copy of this choice.
class PrefsQadaReminderStore implements QadaReminderStore {
  PrefsQadaReminderStore(this._preferences);

  final SharedPreferences _preferences;

  static const storageKey = 'qada_reminder_weekly_v1';

  @override
  Future<bool> load() async => _preferences.getBool(storageKey) ?? false;

  @override
  Future<void> save({required bool on}) async {
    await _preferences.setBool(storageKey, on);
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(storageKey);
  }
}
