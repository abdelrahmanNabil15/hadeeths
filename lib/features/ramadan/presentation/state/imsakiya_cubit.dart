import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/time/zone.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/place_zone.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_times_calculator.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_calendar.dart';

enum ImsakiyaStatus {
  loading,

  /// No place saved yet: the times need one.
  needsPlace,

  /// The calendar does not cover the year or the times cannot be calculated for the place.
  unavailable,
  ready,
}

class ImsakiyaState extends Equatable {
  const ImsakiyaState({
    this.status = ImsakiyaStatus.loading,
    this.imsakiya,
    this.placeName,
    this.today,
  });

  final ImsakiyaStatus status;
  final Imsakiya? imsakiya;

  /// The saved place's name, or null for a device position.
  final String? placeName;

  /// Today's local date at the place (UTC carrier), to highlight its row.
  final DateTime? today;

  @override
  List<Object?> get props => [status, imsakiya, placeName, today];
}

/// Builds the Ramadan month table for the saved place, entirely on the device.
class ImsakiyaCubit extends Cubit<ImsakiyaState> {
  ImsakiyaCubit({
    required this._preferences,
    required this._calculator,
    required this._clock,
    required this._hijri,
  }) : super(const ImsakiyaState());

  final PrayerPreferencesRepository _preferences;
  final PrayerTimesCalculator _calculator;
  final Clock _clock;
  final HijriConverter _hijri;

  Future<void> load() async {
    try {
      final saved = await _preferences.load();
      final place = saved.location;
      if (place == null) {
        emit(const ImsakiyaState(status: ImsakiyaStatus.needsPlace));
        return;
      }
      final zone = zoneForPlace(place);
      final today = zone.localDateAt(_clock.now());
      final season = RamadanCalendar(
        converter: _hijri,
        settings: saved.hijri,
      ).seasonFor(today);
      final table = season == null
          ? null
          : Imsakiya.build(
              season: season,
              calculator: _calculator,
              location: place.point,
              settings: saved.settings,
              zone: zone,
            );
      emit(
        table == null
            ? const ImsakiyaState(status: ImsakiyaStatus.unavailable)
            : ImsakiyaState(
                status: ImsakiyaStatus.ready,
                imsakiya: table,
                placeName: place.name,
                today: today,
              ),
      );
    } on Object {
      emit(const ImsakiyaState(status: ImsakiyaStatus.unavailable));
    }
  }
}
