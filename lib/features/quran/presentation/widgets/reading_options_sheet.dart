import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

enum ReadingOption { mushaf, verseByVerse, translation, tafsir }

/// How the Quran is shown, in one place: the layout, and what is read along with it. Returns what
/// was tapped, null when the sheet is dismissed.
Future<ReadingOption?> showReadingOptions(
  BuildContext context, {
  required AppSettings settings,
  required bool translations,
  required bool tafsir,
}) => showModalBottomSheet<ReadingOption>(
  context: context,
  // Over the navigation bar, which floats above the sections.
  useRootNavigator: true,
  // Large text on a small phone needs more than half the screen.
  isScrollControlled: true,
  builder: (context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.quranReadingOptions,
                  style: AppTypography.of(context).heading,
                ),
              ),
            ),
            for (final (mode, option, label, icon) in [
              (
                QuranReadingMode.mushaf,
                ReadingOption.mushaf,
                l10n.quranReadingModeMushaf,
                Icons.auto_stories_outlined,
              ),
              (
                QuranReadingMode.verseByVerse,
                ReadingOption.verseByVerse,
                l10n.quranReadingModeVerseByVerse,
                Icons.view_agenda_outlined,
              ),
            ])
              _Option(
                option: option,
                icon: icon,
                label: label,
                selected: settings.quranReadingMode == mode,
              ),
            if (translations || tafsir)
              const Divider(
                height: AppSpacing.lg,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
              ),
            if (translations)
              _Option(
                option: ReadingOption.translation,
                icon: Icons.translate,
                label: l10n.quranTranslation,
                value:
                    settings.quranTranslationEditionName ??
                    l10n.quranTranslationNone,
              ),
            if (tafsir)
              _Option(
                option: ReadingOption.tafsir,
                icon: Icons.notes,
                label: l10n.quranTafsir,
                value: settings.quranTafsirEditionName,
              ),
          ],
        ),
      ),
    );
  },
);

class _Option extends StatelessWidget {
  const _Option({
    required this.option,
    required this.icon,
    required this.label,
    this.value,
    this.selected,
  });

  final ReadingOption option;
  final IconData icon;
  final String label;

  /// What is chosen now, for one that opens a list.
  final String? value;

  /// Whether it is the one in use, for one that is chosen here.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final type = AppTypography.of(context);
    final value = this.value;
    return Semantics(
      selected: selected,
      child: ListTile(
        minTileHeight: AppSizes.minTileHeight,
        leading: AppIcon(icon, color: scheme.primary),
        title: Text(
          label,
          style: type.body.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: value == null
            ? null
            : Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: switch (selected) {
          true => AppIcon(Icons.check, color: scheme.primary),
          false => null,
          null => const AppIcon(Icons.chevron_right),
        },
        onTap: () => Navigator.of(context).pop(option),
      ),
    );
  }
}
