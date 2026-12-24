import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/cache/response_cache.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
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
  const SettingsPage({super.key, this.onDeleteAll, this.ramadanLights = false});

  /// Whether this build decorates Home around Ramadan, and so offers to switch that off.
  final bool ramadanLights;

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
                  if (ramadanLights)
                    SettingsSwitchRow(
                      icon: Icons.light_outlined,
                      tint: SettingsTint.gold,
                      title: l10n.ramadanLightsTitle,
                      subtitle: l10n.ramadanLightsHint,
                      value: settings.ramadanLights,
                      onChanged: (on) => cubit.setRamadanLights(on: on),
                    ),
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
                    tint: SettingsTint.gold,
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
                    tint: SettingsTint.gold,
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
                    tint: SettingsTint.gold,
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
                    tint: SettingsTint.gold,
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
                    tint: SettingsTint.slate,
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
                    tint: SettingsTint.slate,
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
    SettingsTint tint = SettingsTint.emerald,
    required String title,
    required T selected,
    required ValueChanged<T> onSelected,
    required List<(T, String)> options,
  }) => SettingsRow(
    icon: icon,
    tint: tint,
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

/// Device, light or dark, as three small pictures of the app: people pick the one that looks
/// right instead of reading what "dark" means.
class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.selected, required this.onSelected});

  final ThemePreference selected;
  final ValueChanged<ThemePreference> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (value, label) in [
            (ThemePreference.system, l10n.themeSystem),
            (ThemePreference.light, l10n.themeLight),
            (ThemePreference.dark, l10n.themeDark),
          ])
            Expanded(
              child: _ThemeOption(
                value: value,
                label: label,
                selected: value == selected,
                onTap: () => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemePreference value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadius.control);
    final preview = switch (value) {
      ThemePreference.light => const _MiniApp(brightness: Brightness.light),
      ThemePreference.dark => const _MiniApp(brightness: Brightness.dark),
      // Half and half: it follows the phone.
      ThemePreference.system => const Stack(
        fit: StackFit.expand,
        children: [
          _MiniApp(brightness: Brightness.light),
          ClipPath(
            clipper: _DiagonalHalf(),
            child: _MiniApp(brightness: Brightness.dark),
          ),
        ],
      ),
    };
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            children: [
              AnimatedContainer(
                duration: context.motion(AppMotion.short),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.control + 3),
                  border: Border.all(
                    color: selected ? scheme.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: AspectRatio(
                  aspectRatio: 0.78,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: ClipRRect(borderRadius: radius, child: preview),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: context.motion(AppMotion.short),
                    child: selected
                        ? Padding(
                            key: const ValueKey('on'),
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpacing.xs,
                            ),
                            child: AppIcon(
                              Icons.radio_button_checked,
                              size: 18,
                              color: scheme.primary,
                            ),
                          )
                        : Padding(
                            key: const ValueKey('off'),
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpacing.xs,
                            ),
                            child: AppIcon(
                              Icons.radio_button_unchecked,
                              size: 18,
                              color: scheme.outline,
                            ),
                          ),
                  ),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextSize.meta + 1,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A sketch of the hadith home in one theme's own colours: the emerald header, the search field
/// and two category rows.
class _MiniApp extends StatelessWidget {
  const _MiniApp({required this.brightness});

  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final light = brightness == Brightness.light;
    final scheme = light ? AppPalette.light : AppPalette.dark;
    final colors = light ? AppColors.light : AppColors.dark;
    Widget bar(double widthFactor, Color color, {double height = 5}) =>
        FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: widthFactor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
            ),
          ),
        );
    Widget row() => Container(
      height: 16,
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: scheme.outlineVariant, width: 0.5),
      ),
      child: bar(0.55, scheme.onSurface.withValues(alpha: 0.55), height: 4),
    );
    // Drawn at one fixed size and scaled to the tile, so it looks the same on every screen.
    return ColoredBox(
      color: scheme.surface,
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 100,
          height: 128,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(7, 9, 7, 8),
                color: colors.hero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    bar(0.3, colors.heroAccent, height: 3),
                    const SizedBox(height: 5),
                    bar(0.7, colors.onHero, height: 6),
                    const SizedBox(height: 7),
                    Container(
                      height: 11,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 6, 7, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    bar(0.35, colors.gold, height: 3),
                    row(),
                    row(),
                    row(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The lower-right half of a box, cut corner to corner.
class _DiagonalHalf extends CustomClipper<Path> {
  const _DiagonalHalf();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_DiagonalHalf oldClipper) => false;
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
      tint: SettingsTint.slate,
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
      tint: SettingsTint.slate,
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
