import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// One section button in [GlassNavigationBar].
class GlassDestination {
  const GlassDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// The app's bottom navigation: a frosted pill that floats above the sections.
///
/// - The content behind it shows through, blurred, so the page keeps going to the bottom of
///   the screen; the scaffold hands the space the pill takes to the pages as bottom padding.
/// - A highlight slides to the selected section, and its label stays visible next to every
///   other label, so nobody has to guess what an icon means.
/// - With "remove animations" on the highlight jumps; with "increase contrast" on the pill is
///   solid instead of see-through.
/// - Each button is a Material [NavigationDestination], so screen readers hear "tab, 2 of 4,
///   selected" as before.
class GlassNavigationBar extends StatelessWidget {
  const GlassNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<GlassDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// The pill's own height, without the space around it.
  static const height = 68.0;

  /// The gap between the highlight and the pill's edge.
  static const _inset = 6.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final solid = MediaQuery.highContrastOf(context);
    final padding = MediaQuery.paddingOf(context);
    final count = destinations.length;
    final radius = BorderRadius.circular(AppRadius.pill);

    final bar = NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      height: height,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: AppTextSize.meta - 1,
          height: 1.2,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
      destinations: [
        for (final destination in destinations)
          NavigationDestination(
            icon: Icon(destination.icon, color: scheme.onSurfaceVariant),
            selectedIcon: Icon(
              destination.selectedIcon,
              color: scheme.onPrimaryContainer,
            ),
            label: destination.label,
          ),
      ],
    );

    final highlight = AnimatedAlign(
      duration: context.reduceMotion ? Duration.zero : AppMotion.medium,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional(
        count == 1 ? 0 : -1 + 2 * selectedIndex / (count - 1),
        0,
      ),
      child: FractionallySizedBox(
        widthFactor: 1 / count,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.all(_inset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: radius,
            ),
          ),
        ),
      ),
    );

    Widget pill = DecoratedBox(
      decoration: BoxDecoration(
        color: solid
            ? scheme.surfaceContainerLowest
            : scheme.surfaceContainerLowest.withValues(
                alpha: light ? 0.72 : 0.66,
              ),
        borderRadius: radius,
        border: Border.all(
          color: solid
              ? scheme.outline
              : scheme.outlineVariant.withValues(alpha: light ? 0.7 : 0.5),
          width: AppBorders.hairline,
        ),
      ),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ExcludeSemantics(child: highlight)),
            // NavigationBar adds the system's bottom inset itself; the pill already sits above it.
            MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              removeLeft: true,
              removeRight: true,
              child: bar,
            ),
          ],
        ),
      ),
    );
    if (!solid) {
      pill = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: pill,
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left + AppSpacing.lg,
        AppSpacing.sm,
        padding.right + AppSpacing.lg,
        padding.bottom > 0 ? padding.bottom : AppSpacing.md,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: AppShadows.soft(scheme),
            ),
            child: ClipRRect(borderRadius: radius, child: pill),
          ),
        ),
      ),
    );
  }
}
