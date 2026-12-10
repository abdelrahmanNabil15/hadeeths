import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/option_group.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';

/// A titled group of rows on one card, the way the phone's own settings are laid out: a quiet
/// heading, the rows separated by hairlines that start where the text starts, and an optional
/// line of explanation under the card.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    this.title,
    this.footer,
    required this.children,
  });

  final String? title;

  /// A sentence under the card that explains the whole group.
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            SectionHeading(title!),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      indent: AppSpacing.lg + SettingsIcon.size + AppSpacing.lg,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.xs,
                0,
              ),
              child: Text(
                footer!,
                style: TextStyle(
                  fontSize: AppTextSize.meta,
                  height: AppLineHeight.body,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The small tinted square that starts a settings row, so each row can be found by its picture
/// as well as its words.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, this.destructive = false});

  final IconData icon;
  final bool destructive;

  static const size = 36.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: destructive ? scheme.errorContainer : scheme.primaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: AppSizes.iconSmall,
          color: destructive
              ? scheme.onErrorContainer
              : scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

TextStyle _titleStyle(ColorScheme scheme, {bool destructive = false}) =>
    TextStyle(
      fontSize: AppTextSize.body + 1,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: destructive ? scheme.error : scheme.onSurface,
    );

TextStyle _subtitleStyle(ColorScheme scheme) => TextStyle(
  fontSize: AppTextSize.meta,
  height: AppLineHeight.body,
  color: scheme.onSurfaceVariant,
);

/// A row that opens something: a list of choices, another page or an action. The current
/// choice, when there is one, is written under the title so it can be read without opening it.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.subtitle,
    this.onTap,
    this.destructive = false,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;

  /// The current choice, shown in the brand colour under the title.
  final String? value;

  /// A line of explanation, shown under the title (and under [value]).
  final String? subtitle;
  final VoidCallback? onTap;
  final bool destructive;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lines = [
      if (value != null)
        Text(
          value!,
          style: TextStyle(
            fontSize: AppTextSize.meta + 1,
            fontWeight: FontWeight.w600,
            height: AppLineHeight.body,
            color: scheme.primary,
          ),
        ),
      if (subtitle != null) Text(subtitle!, style: _subtitleStyle(scheme)),
    ];
    return ListTile(
      minTileHeight: AppSizes.minTileHeight + AppSpacing.sm,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: SettingsIcon(icon, destructive: destructive),
      title: Text(title, style: _titleStyle(scheme, destructive: destructive)),
      subtitle: lines.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines,
            ),
      trailing: showChevron && onTap != null
          ? Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              color: scheme.onSurfaceVariant,
            )
          : null,
      onTap: onTap,
    );
  }
}

/// A row with a switch. The whole row is the control, and a screen reader announces the title,
/// the explanation and the state together.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.subtitle,
    this.haptics = const SystemHaptics(),
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      secondary: icon == null ? null : SettingsIcon(icon!),
      title: Text(title, style: _titleStyle(scheme)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: _subtitleStyle(scheme)),
      value: value,
      onChanged: onChanged == null
          ? null
          : (on) {
              haptics.selection();
              onChanged!(on);
            },
    );
  }
}

/// A bottom sheet with one list of choices; the current one is checked. Choosing closes the sheet
/// and returns the choice (null when the sheet is dismissed).
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T selected,
  List<String?>? subtitles,
  String? explanation,
}) => showModalBottomSheet<T>(
  context: context,
  // Over the navigation bar, which floats above the sections.
  useRootNavigator: true,
  isScrollControlled: true,
  builder: (sheetContext) {
    final scheme = Theme.of(sheetContext).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.of(sheetContext).heading,
                ),
              ),
              if (explanation != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(explanation, style: _subtitleStyle(scheme)),
              ],
              const SizedBox(height: AppSpacing.md),
              OptionGroup<T>(
                options: options,
                selected: selected,
                subtitles: subtitles,
                onSelected: (value) => Navigator.of(sheetContext).pop(value),
              ),
            ],
          ),
        ),
      ),
    );
  },
);

/// A handful of short choices side by side, inside a settings card (for example "at the time",
/// "5 minutes before"…). The chosen one is filled and ticked, never told by colour alone.
class SettingsChoiceChips<T> extends StatelessWidget {
  const SettingsChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.label,
  });

  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T>? onSelected;

  /// A short line above the chips saying what they choose.
  final String? label;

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
          if (label != null) ...[
            Text(label!, style: _subtitleStyle(scheme)),
            const SizedBox(height: AppSpacing.sm),
          ],
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (value, text) in options)
                ChoiceChip(
                  label: Text(text),
                  selected: value == selected,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  labelStyle: TextStyle(
                    fontSize: AppTextSize.body,
                    fontWeight: value == selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: value == selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                  ),
                  selectedColor: scheme.primaryContainer,
                  checkmarkColor: scheme.onPrimaryContainer,
                  side: BorderSide(
                    color: value == selected
                        ? scheme.primary.withValues(alpha: 0.4)
                        : scheme.outlineVariant,
                  ),
                  onSelected: onSelected == null
                      ? null
                      : (_) => onSelected!(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
