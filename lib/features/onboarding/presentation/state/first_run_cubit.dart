import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/notifications/notification_gateway.dart';
import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/features/adhan_sounds/domain/adhan_sound.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';

/// The steps of the first run: the place, then the reminders, then the app.
enum FirstRunStep { place, reminders, done }

/// Why the reminders could not be switched on during the first run.
enum FirstRunProblem {
  /// The system prompt was refused (it may be asked again).
  denied,

  /// Refused for good: only the system settings can change it.
  needsSettings,

  /// This device cannot show notifications.
  unavailable,
}

class FirstRunState extends Equatable {
  const FirstRunState({
    this.step = FirstRunStep.place,
    this.adhan = true,
    this.salawat = true,
    this.exact = true,
    this.adhanOffered = false,
    this.busy = false,
    this.problem,
  });

  final FirstRunStep step;

  /// The choices on the reminders step. All on: the user only turns off what they do not want.
  final bool adhan;
  final bool salawat;

  /// Android only: deliver each reminder on the minute.
  final bool exact;

  /// Whether this phone can play a downloaded adhan with a reminder (otherwise the switch is not
  /// offered and the phone's own sound is used).
  final bool adhanOffered;

  /// The permissions are being asked or the choices saved.
  final bool busy;

  final FirstRunProblem? problem;

  FirstRunState copyWith({
    FirstRunStep? step,
    bool? adhan,
    bool? salawat,
    bool? exact,
    bool? adhanOffered,
    bool? busy,
    FirstRunProblem? problem,
    bool clearProblem = false,
  }) => FirstRunState(
    step: step ?? this.step,
    adhan: adhan ?? this.adhan,
    salawat: salawat ?? this.salawat,
    exact: exact ?? this.exact,
    adhanOffered: adhanOffered ?? this.adhanOffered,
    busy: busy ?? this.busy,
    problem: clearProblem ? null : problem ?? this.problem,
  );

  @override
  List<Object?> get props => [
    step,
    adhan,
    salawat,
    exact,
    adhanOffered,
    busy,
    problem,
  ];
}

/// The adhan the first run turns on: a short recording from the Masjid al-Haram, small enough to
/// download quickly. The user can pick another in the reminders at any time.
final AdhanSound firstRunAdhan = adhanCatalogue.firstWhere(
  (s) => s.id == 'mulla',
);

/// The first run's logic. The place is set through [prayer] (the same steps as the prayer
/// section); once there is one, the reminders step asks for the notification permission and saves
/// the reminders with the adhan and salawat on, so the user does not have to find them later.
class FirstRunCubit extends Cubit<FirstRunState> {
  FirstRunCubit({required this.prayer, required this.services})
    : super(const FirstRunState()) {
    _placeSet = prayer.stream.listen(_onPrayer);
    _onPrayer(prayer.state);
  }

  final PrayerCubit prayer;
  final PrayerServices services;

  late final StreamSubscription<PrayerState> _placeSet;

  /// Looks at what the phone can do. Changes nothing.
  Future<void> load() async {
    final library = services.adhan;
    final offered = library != null && await library.isSupported();
    if (!isClosed) emit(state.copyWith(adhanOffered: offered));
  }

  void _onPrayer(PrayerState s) {
    if (s.status == PrayerStatus.ready && state.step == FirstRunStep.place) {
      emit(state.copyWith(step: FirstRunStep.reminders));
    }
  }

  void setAdhan({required bool on}) => emit(state.copyWith(adhan: on));

  void setSalawat({required bool on}) => emit(state.copyWith(salawat: on));

  void setExact({required bool on}) => emit(state.copyWith(exact: on));

  /// Asks for the notification permission (the page itself is the explanation), then saves the
  /// reminders as chosen. On refusal nothing is switched on and the reason is shown; the user can
  /// still go on with [skip]. On [android] exact timing is a permission of its own, asked next.
  Future<void> turnOn({required bool android}) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearProblem: true));
    final outcome = await services.permissions.ensure(
      AppPermission.notifications,
      explain: () async => true,
    );
    if (outcome != PermissionOutcome.granted) {
      if (isClosed) return;
      emit(
        state.copyWith(
          busy: false,
          problem: switch (outcome) {
            PermissionOutcome.needsSettings => FirstRunProblem.needsSettings,
            PermissionOutcome.unavailable => FirstRunProblem.unavailable,
            _ => FirstRunProblem.denied,
          },
        ),
      );
      return;
    }
    // Android opens its own page for "Alarms & reminders"; without it reminders still arrive, a
    // little late at worst.
    final exact =
        android &&
        state.exact &&
        await services.permissions.ensure(
              AppPermission.exactAlarms,
              explain: () async => true,
            ) ==
            PermissionOutcome.granted;
    final adhan = state.adhanOffered && state.adhan;
    final current = prayer.state.preferences.reminders;
    final base = current.copyWith(
      enabled: true,
      sound: NotificationSound.system,
      exactTiming: exact,
      salawat: current.salawat.copyWith(enabled: state.salawat),
    );
    await prayer.setReminders(
      adhan
          ? base.copyWith(adhanId: firstRunAdhan.id, fullAdhan: false)
          : base.copyWith(clearAdhan: true),
    );
    // Until the recording is on the phone the reminders use the phone's own sound; once it is,
    // they are planned again with the adhan.
    if (adhan) unawaited(_fetchAdhan());
    if (!isClosed) emit(state.copyWith(busy: false, step: FirstRunStep.done));
  }

  Future<void> _fetchAdhan() async {
    final library = services.adhan;
    if (library == null) return;
    try {
      if (!(await library.downloaded()).contains(firstRunAdhan.id)) {
        await library.download(firstRunAdhan);
      }
      await services.reminders.reconcile();
    } on Object {
      // No connection now: the reminders keep the phone's sound, and the adhan can be downloaded
      // later from its page.
    }
  }

  /// Leaves the reminders off and opens the app.
  void skip() => emit(state.copyWith(busy: false, step: FirstRunStep.done));

  Future<void> openSettings() => services.permissions.openSettings();

  @override
  Future<void> close() async {
    await _placeSet.cancel();
    return super.close();
  }
}
