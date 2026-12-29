import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_capsule.dart';

/// The title and a glass button back, over the list, which fades out as it passes under them.
class GlassTopBar extends StatelessWidget {
  const GlassTopBar({
    super.key,
    required this.title,
    required this.color,
    this.action,
  });

  final String title;

  /// What is behind it.
  final Color color;

  /// A second glass button, across from the one back.
  final ({IconData icon, String label, VoidCallback onPressed})? action;

  /// Below the status bar.
  static const height = AppSizes.minTouchTarget + AppSpacing.sm * 2;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color, color.withValues(alpha: 0)],
          stops: const [0, 0.88, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                _GlassButton(
                  icon: Icons.arrow_back,
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: AppTextSize.body,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                if (action case final action?)
                  _GlassButton(
                    icon: action.icon,
                    label: action.label,
                    onPressed: action.onPressed,
                  )
                else
                  const SizedBox(width: AppSizes.minTouchTarget),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.minTouchTarget,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const GlassCapsule(),
        IconButton(
          tooltip: label,
          padding: EdgeInsets.zero,
          icon: AppIcon(icon),
          onPressed: onPressed,
        ),
      ],
    ),
  );
}
