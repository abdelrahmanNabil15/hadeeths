import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/prayer_times/domain/calculation_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_settings.dart';
import 'package:mynewapp/features/prayer_times/domain/method_suggestion.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_location.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';

/// Who decided the calculation method.
enum MethodOrigin {
  /// Nothing decided yet: the first-run default is showing and no place has been set.
  notSet,

  /// Proposed from the country of the first place the user set up, then kept.
  suggested,

  /// Chosen by the user.
  user,
}

/// Everything saved about prayer times: the place and how to calculate.
///
/// The method follows one rule: it is **proposed once**, from the country of the first place the
/// user sets, and from then on it never changes unless the user changes it. Moving to another
/// country or picking another city does not alter it.
class PrayerPreferences extends Equatable {
  PrayerPreferences({
    this.location,
    CalculationSettings? settings,
    this.methodOrigin = MethodOrigin.notSet,
    HijriSettings? hijri,
    ReminderSettings? reminders,
    this.followPlace,
  }) : settings = settings ?? CalculationSettings(),
       hijri = hijri ?? HijriSettings(),
       reminders = reminders ?? ReminderSettings();

  final PrayerLocation? location;
  final CalculationSettings settings;
  final MethodOrigin methodOrigin;

  /// Which Hijri reference to use and the manual day correction. Unlike the method it is never
  /// proposed by the app: it starts as Umm al-Qura with no correction and only the user changes it.
  final HijriSettings hijri;

  /// Prayer reminders. Off until the user switches them on.
  final ReminderSettings reminders;

  /// Whether to read the position when the app is opened and move [location] with the user. Null
  /// until the user has been told about it and answered.
  final bool? followPlace;

  bool get isSetUp => location != null;

  /// The place came from the phone, so it can follow the user (a chosen city never does).
  bool get canFollowPlace => location?.source == LocationSource.gps;

  bool get followsPlace => canFollowPlace && followPlace == true;

  /// The place can follow the user, who has not said yet whether it should.
  bool get asksToFollowPlace => canFollowPlace && followPlace == null;

  PrayerPreferences _copyWith({
    PrayerLocation? location,
    CalculationSettings? settings,
    MethodOrigin? methodOrigin,
    HijriSettings? hijri,
    ReminderSettings? reminders,
    bool? followPlace,
  }) => PrayerPreferences(
    location: location ?? this.location,
    settings: settings ?? this.settings,
    methodOrigin: methodOrigin ?? this.methodOrigin,
    hijri: hijri ?? this.hijri,
    reminders: reminders ?? this.reminders,
    followPlace: followPlace ?? this.followPlace,
  );

  /// Sets the place. The first time (method not yet decided) the method is proposed from the
  /// country: [countryCode] if given, else the place's own. Afterwards only the place changes.
  PrayerPreferences withLocation(PrayerLocation place, {String? countryCode}) {
    if (methodOrigin != MethodOrigin.notSet) return _copyWith(location: place);
    final suggestion = MethodSuggestion.forCountry(
      countryCode ?? place.countryCode,
    );
    return _copyWith(
      location: place,
      settings: settings.copyWith(method: suggestion.method),
      methodOrigin: MethodOrigin.suggested,
    );
  }

  /// The user picked a method. From now on it is theirs.
  PrayerPreferences withMethod(CalculationMethodId method) => _copyWith(
    settings: settings.copyWith(method: method),
    methodOrigin: MethodOrigin.user,
  );

  /// Any other calculation choice (Asr school, high-latitude rule, adjustments). Never touches
  /// the method.
  PrayerPreferences withSettings(CalculationSettings changed) =>
      _copyWith(settings: changed.copyWith(method: settings.method));

  /// The user changed the Hijri reference or the day correction.
  PrayerPreferences withHijri(HijriSettings changed) =>
      _copyWith(hijri: changed);

  /// The user changed the reminder choices.
  PrayerPreferences withReminders(ReminderSettings changed) =>
      _copyWith(reminders: changed);

  /// The user said whether the place follows them.
  PrayerPreferences withFollowPlace({required bool follow}) =>
      _copyWith(followPlace: follow);

  @override
  List<Object?> get props => [
    location,
    settings,
    methodOrigin,
    hijri,
    reminders,
    followPlace,
  ];
}
