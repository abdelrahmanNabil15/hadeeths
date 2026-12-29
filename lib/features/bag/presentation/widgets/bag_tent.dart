import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';

/// The tent over the bag screens, with the packed bag under its lamp.
const bagTent = RamadanTent(
  ornament: TentOrnament.leaves,
  centre: 122,
  below: 146,
  childSize: 172,
  child: ClothEmblem(ClothFigure.bag, size: 172),
);

/// One habit: its picture, its name and a line, and the mark at the end.
class BagHabitRow extends StatelessWidget {
  const BagHabitRow({
    super.key,
    required this.figure,
    required this.title,
    required this.subtitle,
    required this.mark,
    required this.onTap,
  });

  final ClothFigure figure;
  final String title;
  final String subtitle;
  final Widget mark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        canRequestFocus: false,
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              ClothEmblem(figure, size: 64),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: AppFonts.editorial,
                        fontSize: AppTextSize.title,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: AppTextSize.meta,
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              mark,
            ],
          ),
        ),
      ),
    );
  }
}
