import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_start_question.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// "When does Ramadan start where you are?", on glass in the Home sky: three days, the calendar's
/// own chosen, and a tick to keep it.
class RamadanStartCard extends StatefulWidget {
  const RamadanStartCard({
    super.key,
    required this.question,
    required this.onAnswer,
  });

  final RamadanStartQuestion question;
  final ValueChanged<DateTime> onAnswer;

  @override
  State<RamadanStartCard> createState() => _RamadanStartCardState();
}

class _RamadanStartCardState extends State<RamadanStartCard> {
  late DateTime _day = widget.question.season.start;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                // Its own stop for a screen reader, before the days.
                child: MergeSemantics(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.ramadanStartTitle,
                          style: const TextStyle(
                            fontFamily: AppFonts.ui,
                            fontSize: AppTextSize.body,
                            height: 1.4,
                            fontWeight: FontWeight.w800,
                            color: SkyGlass.ink,
                          ),
                        ),
                        Text(
                          l10n.ramadanStartHint,
                          style: const TextStyle(
                            fontFamily: AppFonts.ui,
                            fontSize: AppTextSize.meta,
                            height: 1.4,
                            color: Color(0xE6FFFBF2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _Tick(
                label: l10n.ramadanStartConfirm,
                onTap: () => widget.onAnswer(_day),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassSegments<DateTime>(
            selected: _day,
            onSelected: (day) => setState(() => _day = day),
            options: [
              for (final day in widget.question.days)
                (
                  day,
                  weekdayName(l10n, day.weekday),
                  '${digits.format(day.day)} ${gregorianMonthName(l10n, day.month)}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The round confirm button iOS puts at the top of a sheet.
class _Tick extends StatelessWidget {
  const _Tick({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: PressableScale(
      child: Material(
        color: SkyGlass.ink,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: AppSizes.minTouchTarget,
            child: AppIcon(Icons.check_rounded, color: SkyGlass.onInk),
          ),
        ),
      ),
    ),
  );
}
