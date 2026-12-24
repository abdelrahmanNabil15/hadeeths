import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

/// Gives way softly when [part] changes: what was there fades out first, then the new content
/// fades in while growing a touch into place, so two large texts never lie on each other. Within
/// one [part] the child changes freely. With reduced motion it just changes.
class SoftSwitch extends StatelessWidget {
  const SoftSwitch({super.key, required this.part, required this.child});

  final Object part;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.motion(AppMotion.emphasis),
    switchInCurve: const Interval(0.4, 1, curve: AppMotion.enter),
    // Read backwards by the leaving child: gone by the time the new one starts.
    switchOutCurve: const Interval(0.6, 1, curve: AppMotion.exit),
    // Both stand on the same bottom edge, so neither jumps when their heights differ.
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.bottomStart,
      children: [...previous, ?current],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
        alignment: AlignmentDirectional.centerStart.resolve(
          Directionality.of(context),
        ),
        child: child,
      ),
    ),
    child: KeyedSubtree(key: ValueKey(part), child: child),
  );
}
