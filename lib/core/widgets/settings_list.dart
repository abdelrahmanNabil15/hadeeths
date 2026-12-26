import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_icons.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/core/widgets/option_group.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';
import 'package:mynewapp/core/widgets/tool_glyph.dart';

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

/// The colour family of a [SettingsIcon]. Few on purpose: green for the app itself, gold for the
/// mushaf, grey for storage and information, red for what cannot be undone.
enum SettingsTint { emerald, gold, slate, danger }

/// The small filled square that starts a settings row, so each row can be found by its picture
/// as well as its words. Solid with a white glyph in the light theme; a deep tile with a bright
/// glyph in the dark one, so it never glares at night.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(
    IconData this.icon, {
    super.key,
    this.tint = SettingsTint.emerald,
  }) : glyph = null;

  /// One of the app's own tool drawings, in its colours.
  const SettingsIcon.glyph(
    ToolGlyph this.glyph, {
    super.key,
    this.tint = SettingsTint.emerald,
  }) : icon = null;

  final IconData? icon;
  final ToolGlyph? glyph;
  final SettingsTint tint;

  static const size = 34.0;

  @override
  Widget build(BuildContext context) {
    // The tools are drawn in colour and need no tinted square.
    if (glyph case final drawing?) return ArtIcon(drawing.art, size: size + 4);
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final (Color background, Color foreground) = switch (tint) {
      SettingsTint.emerald =>
        light
            ? (scheme.primary, scheme.onPrimary)
            : (scheme.primaryContainer, scheme.primary),
      SettingsTint.gold =>
        light
            ? (scheme.secondary, scheme.onSecondary)
            : (scheme.secondaryContainer, scheme.secondary),
      SettingsTint.slate =>
        light
            ? (scheme.outline, scheme.surfaceContainerLowest)
            : (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      SettingsTint.danger =>
        light
            ? (scheme.error, scheme.onError)
            : (scheme.errorContainer, scheme.error),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: AppIcon(icon, size: AppSizes.iconSmall, color: foreground),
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
    this.tint = SettingsTint.emerald,
  });

  final IconData icon;
  final SettingsTint tint;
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
      leading: SettingsIcon(
        icon,
        tint: destructive ? SettingsTint.danger : tint,
      ),
      title: Text(title, style: _titleStyle(scheme, destructive: destructive)),
      subtitle: lines.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines,
            ),
      trailing: showChevron && onTap != null
          // Mirrors by itself in Arabic, so it always points onward.
          ? AppIcon(AppIcons.chevron, color: scheme.onSurfaceVariant)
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
    this.tint = SettingsTint.emerald,
    this.haptics = const SystemHaptics(),
  });

  final IconData? icon;
  final SettingsTint tint;
  final String title;
  final String? subtitle;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onChanged = this.onChanged;
    // One node for a screen reader: the title, the explanation and the switch's state.
    return MergeSemantics(
      child: ListTile(
        enabled: onChanged != null,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        leading: icon == null ? null : SettingsIcon(icon!, tint: tint),
        title: Text(title, style: _titleStyle(scheme)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: _subtitleStyle(scheme)),
        trailing: AppSwitch(
          value: value,
          onChanged: onChanged,
          haptics: haptics,
        ),
        onTap: onChanged == null
            ? null
            : () {
                haptics.selection();
                onChanged(!value);
              },
      ),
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
