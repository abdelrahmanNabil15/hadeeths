import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';

/// A card with a title, an optional line of explanation and a switch. The whole row is the control,
/// and a screen reader announces the title, the explanation and the state together.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.haptics = const SystemHaptics(),
  });

  final String title;
  final String? subtitle;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;

  /// A light tick when the switch is flipped (the system decides whether it is felt).
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      // One node for a screen reader: the title, the explanation and the switch's state.
      child: MergeSemantics(
        child: ListTile(
          enabled: onChanged != null,
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: AppTextSize.body + 1,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: AppTextSize.meta,
                    height: AppLineHeight.body,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
          trailing: AppSwitch(
            value: value,
            onChanged: onChanged,
            haptics: haptics,
          ),
          onTap: onChanged == null
              ? null
              : () {
                  haptics.selection();
                  onChanged!(!value);
                },
        ),
      ),
    );
  }
}
