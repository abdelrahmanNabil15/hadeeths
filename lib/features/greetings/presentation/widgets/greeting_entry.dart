import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/greeting_labels.dart';
import 'package:mynewapp/features/greetings/presentation/pages/greeting_studio_page.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Three cards held like a hand of cards.
class GreetingFan extends StatelessWidget {
  const GreetingFan({super.key, this.height = 112, this.eid = false});

  final double height;
  final bool eid;

  @override
  Widget build(BuildContext context) {
    final text = greetingText(
      context,
      eid ? GreetingWords.eidMubarak : GreetingWords.ramadanKareem,
    );
    final card = height * 0.86;
    final width = card * CardFormat.post.width / CardFormat.post.height;
    return ExcludeSemantics(
      child: SizedBox(
        width: width * 1.75,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final (design, turn, across) in const [
              (GreetingDesign.tent, -0.17, -0.95),
              (GreetingDesign.arches, 0.17, 0.95),
              (GreetingDesign.lanterns, 0.0, 0.0),
            ])
              Align(
                alignment: Alignment(across, turn == 0 ? 0 : 0.4),
                child: Transform.rotate(
                  angle: turn,
                  child: SizedBox(
                    width: turn == 0 ? width : width * 0.88,
                    height: turn == 0 ? card : card * 0.88,
                    child: GreetingPreview(
                      design: design,
                      text: text,
                      radius: 9,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The way to the greeting cards from Home, in the days people send them.
class GreetingHomeEntry extends StatelessWidget {
  const GreetingHomeEntry({super.key, required this.eid, required this.onTap});

  final bool eid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const ink = Color(0xFFFFF7E4);
    final title = eid ? l10n.greetingEntryEid : l10n.greetingEntryRamadan;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppFonts.editorial,
            fontSize: 26,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        Text(
          l10n.greetingEntryHint,
          style: const TextStyle(
            fontSize: AppTextSize.meta,
            height: 1.5,
            color: Color(0xE0FFF7E4),
          ),
        ),
      ],
    );
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Semantics(
      button: true,
      label: '$title. ${l10n.greetingEntryHint}',
      excludeSemantics: true,
      onTap: onTap,
      child: PressableScale(
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  Color(0xFF14224A),
                  Color(0xFF3B2A5C),
                  Color(0xFF7A4152),
                ],
              ),
            ),
            child: InkWell(
              canRequestFocus: false,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(child: GreetingFan(eid: eid)),
                          const SizedBox(height: AppSpacing.md),
                          words,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: words),
                          const SizedBox(width: AppSpacing.md),
                          GreetingFan(eid: eid),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
