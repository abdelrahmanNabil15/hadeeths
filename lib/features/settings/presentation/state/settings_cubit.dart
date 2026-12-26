import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/domain/settings_repository.dart';

/// Holds the user's preferences for the whole app. Changes apply immediately and are saved
/// in the background.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository, AppSettings initial) : super(initial);

  final SettingsRepository _repository;

  Future<void> setLanguage(AppLanguage language) =>
      _update(state.copyWith(language: language));

  Future<void> setTheme(ThemePreference theme) =>
      _update(state.copyWith(theme: theme));

  Future<void> setDigits(DigitStyle digits) =>
      _update(state.copyWith(digits: digits));

  Future<void> setQuranReadingMode(QuranReadingMode mode) =>
      _update(state.copyWith(quranReadingMode: mode));

  Future<void> setQuranRiwaya(QuranRiwaya riwaya) =>
      _update(state.copyWith(quranRiwaya: riwaya));

  /// `null` shows no translation. [name] is required when [editionId] is not null, so the
  /// credit line under each verse never needs the edition list reloaded.
  Future<void> setQuranTranslationEdition(int? editionId, {String? name}) =>
      _update(
        editionId == null
            ? state.copyWith(clearQuranTranslationEditionId: true)
            : state.copyWith(
                quranTranslationEditionId: editionId,
                quranTranslationEditionName: name,
              ),
      );

  /// `null` shows no tafsir. [name] is required when [editionId] is not null, same rule as
  /// [setQuranTranslationEdition].
  Future<void> setQuranTafsirEdition(int? editionId, {String? name}) => _update(
    editionId == null
        ? state.copyWith(clearQuranTafsirEditionId: true)
        : state.copyWith(
            quranTafsirEditionId: editionId,
            quranTafsirEditionName: name,
          ),
  );

  /// `null` means no reciter is chosen. [name] is required when [reciterId] is not null, same
  /// rule as [setQuranTranslationEdition].
  Future<void> setQuranReciter(int? reciterId, {String? name}) => _update(
    reciterId == null
        ? state.copyWith(clearQuranReciterId: true)
        : state.copyWith(quranReciterId: reciterId, quranReciterName: name),
  );

  Future<void> setRiwayaColours({required bool shown}) =>
      _update(state.copyWith(quranRiwayaColours: shown));

  Future<void> riwayaTipSeen() =>
      _update(state.copyWith(quranRiwayaTipSeen: true));

  /// The reciter to hear [riwaya] from: each reading has its own.
  Future<void> setRiwayaReciter(QuranRiwaya riwaya, int? reciterId) => _update(
    state.copyWith(
      quranRiwayaReciters: {
        for (final MapEntry(:key, :value) in state.quranRiwayaReciters.entries)
          if (key != riwaya) key: value,
        riwaya: ?reciterId,
      },
    ),
  );

  Future<void> setOfflineCopies({required bool enabled}) =>
      _update(state.copyWith(offlineCopies: enabled));

  Future<void> setAyahMarkerStyle(AyahMarkerStyle style) =>
      _update(state.copyWith(ayahMarkerStyle: style));

  Future<void> setMushafLayoutStyle(MushafLayoutStyle style) =>
      _update(state.copyWith(mushafLayoutStyle: style));

  Future<void> setSurahHeaderStyle(SurahHeaderStyle style) =>
      _update(state.copyWith(surahHeaderStyle: style));

  Future<void> setQuranFullPage({required bool on}) =>
      _update(state.copyWith(quranFullPage: on));

  Future<void> setRamadanLights({required bool on}) =>
      _update(state.copyWith(ramadanLights: on));

  Future<void> setVerseCard(VerseCardDesign design, {required bool story}) =>
      _update(state.copyWith(verseCardDesign: design, verseCardStory: story));

  Future<void> setReadingScale(double scale) => _update(
    state.copyWith(readingScale: AppSettings.snapReadingScale(scale)),
  );

  Future<void> increaseReadingScale() async {
    if (!state.canIncreaseReadingScale) return;
    await setReadingScale(
      AppSettings.readingScales[state.readingScaleIndex + 1],
    );
  }

  Future<void> decreaseReadingScale() async {
    if (!state.canDecreaseReadingScale) return;
    await setReadingScale(
      AppSettings.readingScales[state.readingScaleIndex - 1],
    );
  }

  /// Back to the defaults (after "Delete all my data"); the defaults are saved too.
  Future<void> resetToDefaults() => _update(AppSettings.firstLaunch);

  Future<void> _update(AppSettings next) async {
    if (next == state) return;
    emit(next);
    try {
      await _repository.save(next);
    } catch (_) {
      // The preference still applies for this session; failing to persist it must not break
      // the screen the user is on.
    }
  }
}
