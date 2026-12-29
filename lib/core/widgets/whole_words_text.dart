import 'package:flutter/material.dart';

/// Text that is never broken inside a word: when its longest word is wider than the room there is
/// (large text on a narrow phone), the letters are made just small enough for it.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  /// The width of the longest word of [text] at the reader's own text size.
  static double longestWord(
    BuildContext context,
    String text,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final longest = longestWord(context, text, style);
      final room = constraints.maxWidth;
      return Text(
        text,
        textAlign: textAlign,
        style: longest <= room
            ? style
            // A hair less, so rounding does not break the word after all.
            : style.copyWith(fontSize: style.fontSize! * room / longest * 0.98),
      );
    },
  );
}
