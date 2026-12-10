import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_icons.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_store.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/pages/about_page.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/features/settings/presentation/widgets/reading_size_control.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The settings, in the order people look for them: how the app looks, its language, the mushaf,
/// then what it keeps on the phone. Every row says what is chosen now; choices with more than
/// three options open a short list, so the page itself stays short.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.onDeleteAll});

  /// Deletes everything the app keeps about the user; true when all of it went. Only given when
  /// the newer sections are on (the released app keeps no other data), so the section is hidden
  /// otherwise. On success the app starts afresh, so this page does not stay open.
  final Future<bool> Function()? onDeleteAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ContentWidth(
        child: BlocBuilder<SettingsCubit, AppSettings>(
          builder: (context, settings) => ListView(
            padding: const EdgeInsets.all(
              AppSpacing.lg,
            ).withBottomInset(context),
            children: [
              SettingsSection(
                title: l10n.theme,
                children: [
                  _ThemeChoice(
                    selected: settings.theme,
                    onSelected: cubit.setTheme,
                  ),
                  const _TextSize(),
                ],
              ),
              SettingsSection(
                title: l10n.settingsLanguageHeading,
                children: [
                  _choiceRow(
                    context,
                    icon: Icons.translate,
                    title: l10n.language,
                    selected: settings.language,
                    onSelected: cubit.setLanguage,
                    options: [
                      (AppLanguage.system, l10n.languageSystem),
                      (AppLanguage.arabic, l10n.languageArabic),
                      (AppLanguage.english, l10n.languageEnglish),
                    ],
                  ),
                  _choiceRow(
                    context,
                    icon: Icons.numbers,
                    title: l10n.digitsHeading,
                    selected: settings.digits,
                    onSelected: cubit.setDigits,
                    options: [
                      (DigitStyle.automatic, l10n.digitsAutomatic),
                      (DigitStyle.arabicIndic, l10n.digitsArabicIndic),
                      (DigitStyle.western, l10n.digitsWestern),
                    ],
                  ),
                ],
              ),
              SettingsSection(
                title: l10n.settingsMushafHeading,
                children: [
                  _choiceRow(
                    context,
                    icon: Icons.auto_stories_outlined,
                    title: l10n.mushafLayoutStyleHeading,
                    selected: settings.mushafLayoutStyle,
                    onSelected: cubit.setMushafLayoutStyle,
                    options: [
                      (
                        MushafLayoutStyle.madinah15,
                        l10n.mushafLayoutStyleMadinah15,
                      ),
                      (
                        MushafLayoutStyle.flowing,
                        l10n.mushafLayoutStyleFlowing,
                      ),
                    ],
                  ),
                  _choiceRow(
                    context,
                    icon: Icons.filter_vintage_outlined,
                    title: l10n.ayahMarkerStyleHeading,
                    selected: settings.ayahMarkerStyle,
                    onSelected: cubit.setAyahMarkerStyle,
                    options: [
                      (AyahMarkerStyle.rosette, l10n.ayahMarkerStyleRosette),
                      (
                        AyahMarkerStyle.mushafGlyph,
                        l10n.ayahMarkerStyleMushafGlyph,
                      ),
                      (
                        AyahMarkerStyle.scheherazadeColor,
                        l10n.ayahMarkerStyleScheherazadeColor,
                      ),
                      (
                        AyahMarkerStyle.mushafFont,
                        l10n.ayahMarkerStyleMushafFont,
                      ),
                    ],
                  ),
                  _choiceRow(
                    context,
                    icon: Icons.title,
                    title: l10n.surahHeaderStyleHeading,
                    selected: settings.surahHeaderStyle,
                    onSelected: cubit.setSurahHeaderStyle,
                    options: [
                      (SurahHeaderStyle.madinah, l10n.surahHeaderStyleMadinah),
                      (SurahHeaderStyle.banner, l10n.surahHeaderStyleBanner),
                    ],
                  ),
                  _choiceRow(
                    context,
                    icon: Icons.border_outer,
                    title: l10n.pageFrameStyleHeading,
                    selected: settings.pageFrameStyle,
                    onSelected: cubit.setPageFrameStyle,
                    options: [
                      (PageFrameStyle.madinah, l10n.pageFrameStyleMadinah),
                      (PageFrameStyle.none, l10n.pageFrameStyleNone),
                    ],
                  ),
                ],
              ),
              SettingsSection(
                title: l10n.settingsStorageHeading,
                children: [
                  SettingsSwitchRow(
                    icon: Icons.download_for_offline_outlined,
                    title: l10n.offlineCopies,
                    subtitle: l10n.offlineCopiesHint,
                    value: settings.offlineCopies,
                    onChanged: (v) => cubit.setOfflineCopies(enabled: v),
                  ),
                  const _ClearSavedCopies(),
                  if (context.read<DailyHadithStore?>() case final daily?)
                    _RememberOpened(store: daily),
                ],
              ),
              SettingsSection(
                children: [
                  SettingsRow(
                    icon: AppIcons.info,
                    title: l10n.aboutTitle,
                    onTap: () => Navigator.of(context).push(
                      appRoute<void>(
                        builder: (_) =>
                            AboutPage(extended: onDeleteAll != null),
                      ),
                    ),
                  ),
                ],
              ),
              if (onDeleteAll != null)
                SettingsSection(
                  title: l10n.deleteAllHeading,
                  footer: l10n.deleteAllBody,
                  children: [_DeleteAllButton(onDeleteAll: onDeleteAll!)],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// A row showing the current choice; tapping it opens the list of choices.
  static Widget _choiceRow<T>(
    BuildContext context, {
    required IconData icon,
    required String title,
    required T selected,
    required ValueChanged<T> onSelected,
    required List<(T, String)> options,
  }) => SettingsRow(
    icon: icon,
    title: title,
    value: options.firstWhere((o) => o.$1 == selected).$2,
    onTap: () async {
      final chosen = await showChoiceSheet<T>(
        context,
        title: title,
        options: options,
        selected: selected,
      );
      if (chosen != null && chosen != selected) onSelected(chosen);
    },
  );
}

/// Device, light or dark, side by side: three choices that fit on one line need no list.
class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.selected, required this.onSelected});

  final ThemePreference selected;
  final ValueChanged<ThemePreference> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SegmentedButton<ThemePreference>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.standard,
          minimumSize: WidgetStatePropertyAll(
            Size.fromHeight(AppSizes.minTouchTarget),
          ),
        ),
        selected: {selected},
        onSelectionChanged: (choice) => onSelected(choice.single),
        segments: [
          ButtonSegment(
            value: ThemePreference.system,
            label: Text(l10n.themeSystem),
          ),
          ButtonSegment(
            value: ThemePreference.light,
            label: Text(l10n.themeLight),
          ),
          ButtonSegment(
            value: ThemePreference.dark,
            label: Text(l10n.themeDark),
          ),
        ],
      ),
    );
  }
}

/// The reading size, with its sample line, right on the page: it is the setting people change most.
class _TextSize extends StatelessWidget {
  const _TextSize();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SettingsIcon(Icons.format_size),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  context.l10n.textSize,
                  style: TextStyle(
                    fontSize: AppTextSize.body + 1,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const ReadingSizeControl(),
        ],
      ),
    );
  }
}

/// Removes the saved copies and says so.
class _ClearSavedCopies extends StatelessWidget {
  const _ClearSavedCopies();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsRow(
      icon: Icons.delete_sweep_outlined,
      title: l10n.clearSavedCopies,
      showChevron: false,
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        final message = l10n.savedCopiesCleared;
        await context.read<ResponseCache>().clear();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
    );
  }
}

/// Asks first, then deletes everything. A partial failure is reported here; on success the app
/// restarts from its first page and says so there.
class _DeleteAllButton extends StatelessWidget {
  const _DeleteAllButton({required this.onDeleteAll});

  final Future<bool> Function() onDeleteAll;

  Future<void> _confirm(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAllTitle),
        content: Text(l10n.deleteAllConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAllConfirm),
          ),
        ],
      ),
    );
    if (!(agreed ?? false)) return;
    final partial = l10n.deleteAllPartial;
    final ok = await onDeleteAll();
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(partial)));
    }
  }

  @override
  Widget build(BuildContext context) => SettingsRow(
    icon: Icons.delete_forever_outlined,
    title: context.l10n.deleteAllButton,
    destructive: true,
    showChevron: false,
    onTap: () => _confirm(context),
  );
}

/// Whether the hadith of the day is chosen from the categories the user opens. Switching it off also
/// forgets the ones already remembered.
class _RememberOpened extends StatefulWidget {
  const _RememberOpened({required this.store});

  final DailyHadithStore store;

  @override
  State<_RememberOpened> createState() => _RememberOpenedState();
}

class _RememberOpenedState extends State<_RememberOpened> {
  bool? _on;

  @override
  void initState() {
    super.initState();
    widget.store.remembersOpened().then((on) {
      if (mounted) setState(() => _on = on);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = _on;
    return SettingsSwitchRow(
      icon: Icons.history,
      title: l10n.dailyHadithRemember,
      subtitle: l10n.dailyHadithRememberHint,
      value: on ?? true,
      onChanged: on == null
          ? null
          : (value) async {
              setState(() => _on = value);
              await widget.store.setRemembersOpened(value);
            },
    );
  }
}
