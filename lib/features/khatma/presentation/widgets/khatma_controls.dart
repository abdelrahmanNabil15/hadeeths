import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_icons.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';

/// Controls of the khatma screens, laid out the way iOS does it: large titles, rows grouped on
/// rounded cards, capsule buttons and round buttons floating over the page.

const _groupRadius = 26.0;

/// Whether text is large enough that things side by side should go one under another.
bool khatmaStacks(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// Rows (or anything else) on one rounded card, with hairlines between them.
class KhatmaGroup extends StatelessWidget {
  const KhatmaGroup({super.key, this.label, required this.children});

  final String? label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 6),
            child: Semantics(
              header: true,
              child: Text(
                label!,
                style: TextStyle(
                  fontSize: AppTextSize.meta,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        Material(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(_groupRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 18,
                    endIndent: 18,
                    color: scheme.outlineVariant,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A row of a [KhatmaGroup]: what it is, and its value or a control at the end.
class KhatmaRow extends StatelessWidget {
  const KhatmaRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.leading,
    this.selected,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? leading;
  final Widget? trailing;

  /// Not null for one choice among others.
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final quiet = TextStyle(
      fontSize: AppTextSize.meta + 1,
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );
    final stacked = value != null && khatmaStacks(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: AppTextSize.body,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        if (subtitle != null) Text(subtitle!, style: quiet),
        if (stacked) Text(value!, style: quiet),
      ],
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(child: words),
            if (value != null && !stacked) ...[
              const SizedBox(width: AppSpacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: Text(value!, textAlign: TextAlign.end, style: quiet),
              ),
            ],
            if (selected ?? false) ...[
              const SizedBox(width: AppSpacing.md),
              AppIcon(Icons.check_rounded, color: scheme.primary),
            ],
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.md),
              trailing!,
            ],
            if (onTap != null && selected == null && trailing == null)
              AppIcon(
                AppIcons.chevron,
                size: AppSizes.iconSmall,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}

/// The one main action of a screen, a full-width capsule.
class KhatmaButton extends StatelessWidget {
  const KhatmaButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.ink,
  });

  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressableScale(
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          shape: const StadiumBorder(),
          backgroundColor: color ?? scheme.primary,
          foregroundColor: ink ?? scheme.onPrimary,
          textStyle: const TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: 17,
            height: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// A round button that floats at the top of a page or a sheet.
class KhatmaRoundButton extends StatelessWidget {
  const KhatmaRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Filled for the button that confirms.
  final bool filled;

  static const size = 48.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: AppShadows.soft(scheme),
          ),
          child: Material(
            color: filled
                ? scheme.primary
                : scheme.surfaceContainerLowest.withValues(alpha: 0.92),
            shape: CircleBorder(
              side: BorderSide(
                color: filled ? scheme.primary : scheme.outlineVariant,
                width: AppBorders.hairline,
              ),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: AppIcon(
                    icon,
                    size: 22,
                    color: filled ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A few choices side by side on one capsule; one under another when text is large.
class KhatmaSegments<T> extends StatelessWidget {
  const KhatmaSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stacked = khatmaStacks(context);
    // The chosen piece stands above its track, so in the dark it is the lighter of the two.
    final raised = scheme.brightness == Brightness.dark
        ? scheme.surfaceContainerHighest
        : scheme.surfaceContainerLowest;
    Widget piece(T value, String label) {
      final on = value == selected;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        onTap: () => onSelected(value),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelected(value),
          child: AnimatedContainer(
            duration: context.motion(AppMotion.medium),
            curve: AppMotion.standard,
            // The track's own edge is part of what can be pressed: 48 in all.
            margin: const EdgeInsets.symmetric(vertical: 3),
            constraints: const BoxConstraints(minHeight: 42),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: on ? raised : raised.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(21),
              boxShadow: on ? AppShadows.soft(scheme) : const [],
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTextSize.meta,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    final pieces = [
      for (final MapEntry(:key, :value) in options.entries) piece(key, value),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: pieces,
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final p in pieces) Expanded(child: p)],
                ),
              ),
      ),
    );
  }
}

/// A small suggestion to press.
class KhatmaChip extends StatelessWidget {
  const KhatmaChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      // Drawn 40 high; the space above and below can be pressed too.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: selected ? scheme.primary : scheme.primaryContainer,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? scheme.onPrimary
                            : scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of something is read, as a slim bar. The numbers beside it say it in words.
class KhatmaBar extends StatelessWidget {
  const KhatmaBar(this.share, {super.key});

  final double share;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: share,
          minHeight: 8,
          color: scheme.primary,
          backgroundColor: scheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}

/// A large serif title, as at the top of an iOS page.
class KhatmaLargeTitle extends StatelessWidget {
  const KhatmaLargeTitle(this.text, {super.key, this.size = 34});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: AppFonts.editorial,
        fontSize: size,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}
