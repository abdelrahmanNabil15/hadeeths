/// The user's choice about the weekly make-up fasts reminder. Off until switched on.
abstract interface class QadaReminderStore {
  Future<bool> load();

  Future<void> save({required bool on});

  /// Forgets the choice ("Delete all my data").
  Future<void> clear();
}

/// What came of asking to switch the reminder on.
enum QadaReminderOutcome {
  /// The reminder is on (or was switched off).
  done,

  /// The user closed the explanation, so the system prompt never appeared.
  declined,

  /// The system prompt was refused.
  denied,

  /// Refused for good: only the system settings can change it.
  needsSettings,

  /// This device cannot show notifications.
  unavailable,
}

/// The weekly reminder as the make-up fasts screen uses it.
abstract interface class QadaReminders {
  Future<bool> isOn();

  /// Switches the reminder on or off. Switching on explains first, then asks the system for the
  /// notification permission; when it is not granted the reminder stays off.
  Future<QadaReminderOutcome> setOn(
    bool on, {
    required Future<bool> Function() explain,
  });

  /// Plans the system's reminders again, after the count of days owed changed (a reminder is only
  /// sent while something is owed). Never throws.
  Future<void> refresh();

  /// Opens the system's settings for the app, where a refused permission can be changed.
  Future<void> openSettings();
}
