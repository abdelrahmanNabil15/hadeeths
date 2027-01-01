import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';

/// Opens the verses [from] to [to] of a sura by number, to pick one from.
Future<int?> pickVerse(
  BuildContext context, {
  required String title,
  required int from,
  required int to,
  required int selected,
}) => showModalBottomSheet<int>(
  context: context,
  useRootNavigator: true,
  builder: (context) =>
      _VerseGrid(title: title, from: from, to: to, selected: selected),
);

/// A choice on glass with its name over it, such as one end of the chosen verses; a tap opens what
/// there is to pick from.
class GlassField extends StatelessWidget {
  const GlassField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: size,
      height: 1.3,
      fontWeight: weight,
      color: SkyGlass.ink,
    );
    const radius = BorderRadius.all(Radius.circular(16));
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: const Color(0x3D000000),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: style(AppTextSize.meta, FontWeight.w600),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: style(AppTextSize.body, FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const AppIcon(Icons.expand_more, color: SkyGlass.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The verses of a sura by number, open at the one chosen now.
class _VerseGrid extends StatelessWidget {
  const _VerseGrid({
    required this.title,
    required this.from,
    required this.to,
    required this.selected,
  });

  final String title;
  final int from;
  final int to;
  final int selected;

  static const _tall = 56.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final digits = context.digits;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: AppTypography.of(context).heading),
            ),
          ),
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final across = math.max(4, constraints.maxWidth ~/ 72);
                final row = (selected - from) ~/ across;
                return GridView.builder(
                  shrinkWrap: true,
                  controller: ScrollController(
                    initialScrollOffset: math.max(0, row - 1) * _tall,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: across,
                    mainAxisExtent: _tall,
                  ),
                  itemCount: to - from + 1,
                  itemBuilder: (context, i) {
                    final verse = from + i;
                    final chosen = verse == selected;
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Semantics(
                        selected: chosen,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(verse),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.padded,
                            backgroundColor: chosen
                                ? scheme.primary
                                : scheme.surfaceContainerHighest,
                            foregroundColor: chosen
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(digits.format(verse)),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
