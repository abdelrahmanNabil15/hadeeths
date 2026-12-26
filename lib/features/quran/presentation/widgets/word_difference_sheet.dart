import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/word_compare_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/riwaya_words.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// What a colour of the text means.
class WordChangeTag extends StatelessWidget {
  const WordChangeTag(this.change, {super.key});

  final WordChange change;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: RiwayaWords.colourOf(context, change),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(switch (change) {
          WordChange.word => context.l10n.quranWordOther,
          WordChange.sound => context.l10n.quranSoundOther,
        }, style: AppTypography.of(context).label),
      ),
    ],
  );
}

/// Both colours and what they mean.
class WordChangeKey extends StatelessWidget {
  const WordChangeKey({super.key});

  @override
  Widget build(BuildContext context) => const Wrap(
    alignment: WrapAlignment.spaceEvenly,
    spacing: AppSpacing.lg,
    runSpacing: AppSpacing.xs,
    children: [WordChangeTag(WordChange.word), WordChangeTag(WordChange.sound)],
  );
}

/// Tells once what the colours are, over the page they are on.
Future<void> showRiwayaTip(BuildContext context) => _show(
  context,
  (context) => [
    const WordChangeKey(),
    const SizedBox(height: AppSpacing.sm),
    Text(
      context.l10n.quranWordTip,
      textAlign: TextAlign.center,
      style: AppTypography.of(context).body,
    ),
    const SizedBox(height: AppSpacing.lg),
    FilledButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(context.l10n.quranWordTipDone),
    ),
  ],
);

/// A word of [riwaya] beside what Hafs has in its place, to see and to hear. [listen] is null where
/// nothing can be played; [before] is the word before in each, where they are said as one.
Future<void> showWordDifference(
  BuildContext context, {
  required QuranRiwaya riwaya,
  required WordChange change,
  required String word,
  required String hafs,
  (String, String)? before,
  required WordCompareCubit Function()? listen,
}) => _show(context, (context) {
  final sides = _changed(word, hafs);
  Widget words(QuranRiwaya? heard) => IntrinsicHeight(
    child: Row(
      children: [
        Expanded(
          child: _Side(
            riwaya: riwaya,
            change: change,
            before: before?.$1,
            word: word,
            changed: sides.$1,
            heard: heard == riwaya,
          ),
        ),
        const VerticalDivider(
          width: AppSpacing.md,
          indent: AppSpacing.md,
          endIndent: AppSpacing.sm,
        ),
        Expanded(
          child: _Side(
            riwaya: QuranRiwaya.hafs,
            change: change,
            before: before?.$2,
            word: hafs,
            changed: sides.$2,
            heard: heard == QuranRiwaya.hafs,
          ),
        ),
      ],
    ),
  );
  return [
    Center(child: WordChangeTag(change)),
    const SizedBox(height: AppSpacing.sm),
    if (listen == null)
      words(null)
    else
      BlocProvider(
        create: (_) => listen(),
        child: BlocBuilder<WordCompareCubit, WordCompareState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              words(state.heard),
              const SizedBox(height: AppSpacing.md),
              if (state.failure case final failure?)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    failureMessage(context.l10n, failure),
                    textAlign: TextAlign.center,
                    style: AppTypography.of(context).body,
                  ),
                ),
              FilledButton.icon(
                onPressed: context.read<WordCompareCubit>().listen,
                icon: state.loading
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                    : AppIcon(
                        state.failure == null ? Icons.volume_up : Icons.refresh,
                      ),
                label: Text(context.l10n.quranWordListen),
              ),
            ],
          ),
        ),
      ),
  ];
});

Future<void> _show(
  BuildContext context,
  List<Widget> Function(BuildContext context) children,
) => showModalBottomSheet<void>(
  context: context,
  // Over the navigation bar, which floats above the sections.
  useRootNavigator: true,
  isScrollControlled: true,
  // Only enough to set it apart: the word is seen in its place on the page.
  barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.2),
  builder: (context) => SafeArea(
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
        children: children(context),
      ),
    ),
  ),
);

/// The word in one reading, with the part that differs in the colour of the difference.
class _Side extends StatelessWidget {
  const _Side({
    required this.riwaya,
    required this.change,
    required this.before,
    required this.word,
    required this.changed,
    required this.heard,
  });

  final QuranRiwaya riwaya;
  final WordChange change;
  final String? before;
  final String word;
  final TextRange changed;
  final bool heard;

  @override
  Widget build(BuildContext context) {
    final colour = RiwayaWords.colourOf(context, change);
    final type = AppTypography.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: context.motion(AppMotion.short),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: heard ? 0.12 : 0),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Directionality(
            textDirection: TextDirection.rtl,
            // One line, whatever the text size: a word is not broken.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    if (before case final before?)
                      TextSpan(
                        text: '$before ',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    TextSpan(text: changed.textBefore(word)),
                    TextSpan(
                      text: changed.textInside(word),
                      style: TextStyle(color: colour),
                    ),
                    TextSpan(text: changed.textAfter(word)),
                  ],
                ),
                style: quranTextStyle(
                  context,
                  scale: 1.35,
                ).forRiwaya(riwaya).copyWith(height: 2),
              ),
            ),
          ),
          Text(
            riwayaName(context.l10n, riwaya),
            textAlign: TextAlign.center,
            style: type.label.copyWith(
              color: heard ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A letter with its marks, and how the two prints would write it alike.
typedef _Letter = ({int start, int end, String said});

List<_Letter> _letters(String word) => [
  for (final match in RegExp(
    '[^\u064b-\u065f\u0670\u06d6-\u06ed\u0640]'
    '[\u064b-\u065f\u0670\u06d6-\u06ed\u0640]*',
  ).allMatches(word))
    (start: match.start, end: match.end, said: _said(match[0]!)),
];

String _said(String letter) {
  // The alif that is only a way into the word: its vowel is where the word before ends.
  if (letter.startsWith('ٱ') || letter.contains('\u06ec') && letter[0] == 'ا') {
    return 'ا';
  }
  return letter
      .replaceAll(RegExp('[\u0640\u06d6-\u06dc\u06df\u06ec\u0653]'), '')
      .replaceAll('\u06e1', '\u0652')
      .replaceAll('\u0657', '\u064b')
      .replaceAll('\u065e', '\u064c')
      .replaceAll('\u0656', '\u064d')
      .replaceAll(RegExp('[ىے]'), 'ي');
}

/// The part of each word that the other does not have, all of it when they cannot be told apart.
(TextRange, TextRange) _changed(String a, String b) {
  final x = _letters(a);
  final y = _letters(b);
  var start = 0;
  while (start < x.length &&
      start < y.length &&
      x[start].said == y[start].said) {
    start++;
  }
  var end = 0;
  while (end < x.length - start &&
      end < y.length - start &&
      x[x.length - 1 - end].said == y[y.length - 1 - end].said) {
    end++;
  }
  TextRange range(List<_Letter> letters, String word) {
    final last = letters.length - end;
    if (start >= last) return TextRange.collapsed(word.length);
    return TextRange(start: letters[start].start, end: letters[last - 1].end);
  }

  if (start == x.length && start == y.length) {
    return (
      TextRange(start: 0, end: a.length),
      TextRange(start: 0, end: b.length),
    );
  }
  return (range(x, a), range(y, b));
}
