import 'package:equatable/equatable.dart';

/// Reminders for the days of Ramadan only: one before iftar and one before suhoor ends. Each is
/// off until the user switches it on, and neither depends on the prayer reminders.
class RamadanReminderSettings extends Equatable {
  RamadanReminderSettings({
    this.iftar = false,
    this.suhoor = false,
    this.suhoorMinutes = 45,
  }) {
    if (!suhoorOptions.contains(suhoorMinutes)) {
      throw ArgumentError.value(
        suhoorMinutes,
        'suhoorMinutes',
        'must be one of $suhoorOptions',
      );
    }
  }

  /// How long before Maghrib the iftar reminder comes.
  static const iftarMinutes = 10;

  /// Minutes before Fajr that the suhoor reminder can be set for.
  static const suhoorOptions = [15, 30, 45, 60, 90];

  final bool iftar;
  final bool suhoor;

  /// Kept while [suhoor] is off.
  final int suhoorMinutes;

  bool get active => iftar || suhoor;

  RamadanReminderSettings copyWith({
    bool? iftar,
    bool? suhoor,
    int? suhoorMinutes,
  }) => RamadanReminderSettings(
    iftar: iftar ?? this.iftar,
    suhoor: suhoor ?? this.suhoor,
    suhoorMinutes: suhoorMinutes ?? this.suhoorMinutes,
  );

  @override
  List<Object?> get props => [iftar, suhoor, suhoorMinutes];
}
