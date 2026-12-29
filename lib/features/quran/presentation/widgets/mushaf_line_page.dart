import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/widgets/ayah_marker.dart';
import 'package:mynewapp/features/quran/presentation/widgets/marker_digits.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_surah_header.dart';
import 'package:mynewapp/features/quran/presentation/widgets/playing_verse.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The band behind a verse being recited, as a share of the script's size: all of a line's marks,
/// short of the next line's.
const _bandHeight = 1.66;

/// How much larger the page font is on the opening pages, as in the print.
const _openingScale = 1.25;

/// The font the 15-line pages are set in: the King Fahd Complex's own Uthmani Hafs script, the one
/// the bundled lines file's text is written for.
const mushafFontFamily = 'KFGQPCHafs';

/// One page of the 15-line Madinah mushaf, line for line as printed: every line holds exactly the
/// words it holds in the printed copy and is justified edge to edge; a sura's name and its basmala
/// each take a line of their own. Pages 1 and 2 are set, as in the print, as a narrower block in
/// the middle of the page.
///
/// The page is always [width] wide and [height] tall (fifteen lines of [lineHeight]), so it can be
/// scaled whole to the screen like a sheet of paper. A line that would not fit at the page's size
/// (rare) is shrunk on its own rather than wrapped, so the page's lines never move. Given more
/// height than that, the same lines stand further apart; the script keeps its size.
///
/// With [glyphs] and [qcf] (the page's QCF V2 font, once loaded) the verse lines are drawn in the
/// printed mushaf's own page font: the calligrapher's words, joined and stretched as printed, with
/// the print's own verse-end ornaments. Otherwise they are set in the bundled KFGQPC Hafs font.
class MushafLinePage extends StatelessWidget {
  const MushafLinePage({
    super.key,
    required this.lines,
    required this.page,
    required this.width,
    required this.bookmarks,
    required this.onVerseActions,
    this.markerStyle = AyahMarkerStyle.rosette,
    this.glyphs,
    this.basmalaGlyphs,
    this.qcf,
  });

  final List<MushafLine> lines;
  final int page;
  final double width;
  final List<VerseRef> bookmarks;
  final AyahMarkerStyle markerStyle;
  final void Function(VerseRef verse) onVerseActions;

  /// The page's lines as QCF V2 glyphs (see [MushafGlyphs.page]); null without them.
  final List<List<GlyphPiece>?>? glyphs;

  /// The basmala in page 1's font (see [MushafGlyphs.basmala]).
  final List<String>? basmalaGlyphs;

  /// The loaded QCF V2 fonts for this page; null until they are ready.
  final QcfPageFonts? qcf;

  /// The QCF V2 script's size, as a fraction of the page's width: a full printed line is about
  /// 15.4 to 15.8 of its em, so this leaves a little air between the words when justified.
  static const qcfFontSizeFactor = 1 / 16.4;

  /// The page's proportions: fifteen lines, each this fraction of the page's width.
  static const lineHeightFactor = 0.112;

  /// The script's size, as a fraction of a line's height.
  static const fontSizeFactor = 0.5;

  double get lineHeight => width * lineHeightFactor;
  double get height => lineHeight * 15;

  @override
  Widget build(BuildContext context) {
    final opening = page <= 2;
    final style = TextStyle(
      fontFamily: mushafFontFamily,
      fontSize: lineHeight * fontSizeFactor,
      height: 1,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final qcf = this.qcf;
    final glyphs = this.glyphs;
    final basmalaGlyphs = this.basmalaGlyphs;
    final basmalaFamily = qcf?.basmala;
    Widget lineAt(int index, double lineWidth) => SizedBox(
      width: lineWidth,
      height: lineHeight,
      child: switch (lines[index]) {
        SuraNameLine(:final sura) => MushafSuraHeader(
          sura: sura,
          height: lineHeight,
        ),
        BasmalaLine(:final text)
            when basmalaFamily != null && basmalaGlyphs != null =>
          Semantics(
            label: text,
            excludeSemantics: true,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: QcfGlyphs(
                  basmalaGlyphs.join(' '),
                  style: style.copyWith(
                    fontFamily: basmalaFamily,
                    fontSize: width * qcfFontSizeFactor,
                  ),
                ),
              ),
            ),
          ),
        BasmalaLine(:final text) => _CenteredWords(
          words: text.split(' '),
          style: style,
          width: lineWidth,
        ),
        VerseLine(:final pieces) when qcf != null && glyphs != null =>
          _QcfLineView(
            pieces: pieces,
            glyphs: glyphs[index]!,
            style: style.copyWith(
              fontFamily: qcf.page,
              fontSize:
                  width * qcfFontSizeFactor * (opening ? _openingScale : 1),
            ),
            width: lineWidth,
            centered: opening,
            bookmarks: bookmarks,
            onVerseActions: onVerseActions,
          ),
        VerseLine(:final pieces) => _VerseLineView(
          pieces: pieces,
          style: style,
          width: lineWidth,
          centered: opening,
          bookmarks: bookmarks,
          markerStyle: markerStyle,
          onVerseActions: onVerseActions,
        ),
      },
    );

    final Widget body;
    if (opening) {
      // The sura's name across the top; the rest a narrower block centred on the page.
      final blockWidth = width * 0.72;
      body = Column(
        children: [
          lineAt(0, width),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i < lines.length; i++) lineAt(i, blockWidth),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [for (var i = 0; i < lines.length; i++) lineAt(i, width)],
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(width: width, height: height, child: body),
    );
  }
}

/// A line of verse text, justified to [width]: its words spread so the first touches the right
/// edge and the last (or the last verse number) the left, as in the printed page.
class _VerseLineView extends StatelessWidget {
  const _VerseLineView({
    required this.pieces,
    required this.style,
    required this.width,
    required this.centered,
    required this.bookmarks,
    required this.markerStyle,
    required this.onVerseActions,
  });

  final List<VersePiece> pieces;
  final TextStyle style;
  final double width;
  final bool centered;
  final List<VerseRef> bookmarks;
  final AyahMarkerStyle markerStyle;
  final void Function(VerseRef verse) onVerseActions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final fontSize = style.fontSize!;
    final markerSize = markerStyle == AyahMarkerStyle.mushafFont
        ? fontSize
        : fontSize * 1.35;
    final tokens = <Widget>[];
    final widths = <(VerseRef, double)>[];
    for (final piece in pieces) {
      final ref = piece.ref;
      final marked = bookmarks.contains(ref);
      for (final word in piece.words.expand((w) => w.split(' '))) {
        widths.add((ref, _textWidth(word, style)));
        tokens.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPress: () => onVerseActions(ref),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: marked ? colors.goldSoft.withValues(alpha: 0.5) : null,
              ),
              child: Text(
                word,
                style: style,
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
        );
      }
      if (piece.endsHere) {
        // The verse's number, in the marker the reader chose (the font's own ornament is as wide
        // as its glyph; the others are square).
        widths.add((
          ref,
          markerStyle == AyahMarkerStyle.mushafFont
              ? _textWidth(
                  arabicIndicDigits(piece.verse),
                  style.copyWith(fontSize: markerSize * 0.95),
                )
              : markerSize,
        ));
        tokens.add(
          Semantics(
            label: l10n.quranVerseLabel(context.digits.format(piece.verse)),
            onLongPressHint: marked
                ? l10n.quranBookmarkRemove
                : l10n.quranBookmarkAdd,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: () => onVerseActions(ref),
              child: AyahMarker(
                style: markerStyle,
                number: piece.verse,
                bookmarked: marked,
                size: markerSize,
              ),
            ),
          ),
        );
      }
    }
    final natural = widths.fold(0.0, (sum, w) => sum + w.$2);
    final minGap = fontSize * 0.28;
    final needed = natural + minGap * (tokens.length - 1);
    // A short line (the end of a sura, or the opening pages) is centred with even spaces rather
    // than pulled apart.
    final justify = !centered && needed <= width && needed > width * 0.6;
    if (justify) {
      return PlayingBand(
        words: widths,
        gap: (width - natural) / math.max(1, tokens.length - 1),
        height: style.fontSize! * _bandHeight,
        child: Row(
          mainAxisAlignment: tokens.length == 1
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          children: tokens,
        ),
      );
    }
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: PlayingBand(
          words: widths,
          gap: minGap * 1.3,
          height: style.fontSize! * _bandHeight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < tokens.length; i++) ...[
                if (i > 0) SizedBox(width: minGap * 1.3),
                tokens[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A line of verse text in its page's QCF V2 font: each word is the print's own glyph, spread so
/// the line runs edge to edge as printed. The glyphs are private-use characters, so screen readers
/// are given the words' text from [pieces] instead.
class _QcfLineView extends StatelessWidget {
  const _QcfLineView({
    required this.pieces,
    required this.glyphs,
    required this.style,
    required this.width,
    required this.centered,
    required this.bookmarks,
    required this.onVerseActions,
  });

  final List<VersePiece> pieces;
  final List<GlyphPiece> glyphs;
  final TextStyle style;
  final double width;
  final bool centered;
  final List<VerseRef> bookmarks;
  final void Function(VerseRef verse) onVerseActions;

  @override
  Widget build(BuildContext context) {
    final (tokens, widths) = _qcfTokens(
      context,
      pieces: pieces,
      glyphs: glyphs,
      style: style,
      bookmarks: bookmarks,
      onVerseActions: onVerseActions,
    );
    final natural = widths.fold(0.0, (sum, w) => sum + w.$2);
    final minGap = style.fontSize! * 0.12;
    final needed = natural + minGap * (tokens.length - 1);
    // Every full printed line is set to the same width; a short one (the end of a sura, the
    // opening pages) is centred.
    final justify = !centered && needed <= width && needed > width * 0.8;
    if (justify) {
      return PlayingBand(
        words: widths,
        gap: (width - natural) / math.max(1, tokens.length - 1),
        height: style.fontSize! * _bandHeight,
        child: Row(
          mainAxisAlignment: tokens.length == 1
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          children: tokens,
        ),
      );
    }
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: PlayingBand(
          words: widths,
          gap: minGap * 2,
          // The opening pages' larger writing has lines no further apart.
          height:
              style.fontSize! * _bandHeight / (centered ? _openingScale : 1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < tokens.length; i++) ...[
                if (i > 0) SizedBox(width: minGap * 2),
                tokens[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One widget per printed word of [glyphs] (and one per verse-end ornament), in the page's QCF V2
/// font: long-press acts on the word's verse, a bookmarked verse is tinted, and a screen reader
/// hears each verse's words (from [pieces]) and its number rather than the private-use glyphs.
/// Also returns each word's verse and natural width at [style], for justifying a printed line.
(List<Widget>, List<(VerseRef, double)>) _qcfTokens(
  BuildContext context, {
  required List<VersePiece> pieces,
  required List<GlyphPiece> glyphs,
  required TextStyle style,
  required List<VerseRef> bookmarks,
  required void Function(VerseRef verse) onVerseActions,
  VerseRef? tinted,
}) {
  final l10n = context.l10n;
  final colors = AppColors.of(context);
  final tokens = <Widget>[];
  final widths = <(VerseRef, double)>[];
  Widget glyph(String text, {Color? color}) => QcfGlyphs(
    text,
    style: color == null ? style : style.copyWith(color: color),
  );
  for (var p = 0; p < glyphs.length; p++) {
    final piece = glyphs[p];
    final ref = piece.ref;
    final marked = bookmarks.contains(ref);
    final behind = ref == tinted
        ? PlayingVerse.tint(context)
        : marked
        ? colors.goldSoft.withValues(alpha: 0.5)
        : null;
    final words = pieces[p].words.join(' ');
    for (var w = 0; w < piece.words.length; w++) {
      widths.add((ref, _textWidth(piece.words[w], style)));
      final view = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: () => onVerseActions(ref),
        child: DecoratedBox(
          decoration: BoxDecoration(color: behind),
          child: glyph(piece.words[w]),
        ),
      );
      // The piece's words are read once, on its first glyph.
      tokens.add(
        w == 0
            ? Semantics(label: words, excludeSemantics: true, child: view)
            : ExcludeSemantics(child: view),
      );
    }
    final end = piece.end;
    if (end != null) {
      widths.add((ref, _textWidth(end, style)));
      tokens.add(
        Semantics(
          label: l10n.quranVerseLabel(context.digits.format(piece.verse)),
          onLongPressHint: marked
              ? l10n.quranBookmarkRemove
              : l10n.quranBookmarkAdd,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPress: () => onVerseActions(ref),
            child: DecoratedBox(
              decoration: BoxDecoration(color: behind),
              child: glyph(end, color: colors.gold),
            ),
          ),
        ),
      );
    }
  }
  return (tokens, widths);
}

/// A page of the 15-line mushaf at a larger (or smaller) reading size, still in the printed
/// mushaf's own QCF V2 page font: the page's words run on as one right-to-left paragraph per sura,
/// wrapping to the screen instead of keeping the printed lines, which could only be shown at this
/// size by scrolling sideways. Sura names and the basmala keep their own lines; the words, their
/// order and the verse-end ornaments are exactly those of the page.
class MushafFlowPage extends StatelessWidget {
  const MushafFlowPage({
    super.key,
    required this.lines,
    required this.glyphs,
    required this.qcf,
    required this.fontSize,
    required this.bookmarks,
    required this.onVerseActions,
    this.basmalaGlyphs,
  });

  final List<MushafLine> lines;

  /// The page's lines as QCF V2 glyphs (see [MushafGlyphs.page]).
  final List<List<GlyphPiece>?> glyphs;

  /// The basmala in page 1's font (see [MushafGlyphs.basmala]).
  final List<String>? basmalaGlyphs;

  /// The loaded QCF V2 fonts for this page.
  final QcfPageFonts qcf;

  /// The script's size, already including the reader's chosen size and the system text size.
  final double fontSize;
  final List<VerseRef> bookmarks;
  final void Function(VerseRef verse) onVerseActions;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: qcf.page,
      fontSize: fontSize,
      height: 1,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final blocks = <Widget>[];
    var paragraph = <Widget>[];
    void endParagraph() {
      if (paragraph.isEmpty) return;
      blocks.add(
        Wrap(
          spacing: fontSize * 0.28,
          runSpacing: fontSize * 0.7,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: paragraph,
        ),
      );
      paragraph = <Widget>[];
    }

    final basmalaFamily = qcf.basmala;
    final basmalaGlyphs = this.basmalaGlyphs;
    for (var i = 0; i < lines.length; i++) {
      switch (lines[i]) {
        case SuraNameLine(:final sura):
          endParagraph();
          blocks.add(MushafSuraHeader(sura: sura, height: fontSize * 2.4));
        case BasmalaLine(:final text):
          endParagraph();
          blocks.add(
            Semantics(
              label: text,
              excludeSemantics: true,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: basmalaFamily != null && basmalaGlyphs != null
                      ? QcfGlyphs(
                          basmalaGlyphs.join(' '),
                          style: style.copyWith(fontFamily: basmalaFamily),
                        )
                      : Text(
                          text,
                          style: style.copyWith(fontFamily: mushafFontFamily),
                          textScaler: TextScaler.noScaling,
                        ),
                ),
              ),
            ),
          );
        case VerseLine(:final pieces):
          final (tokens, _) = _qcfTokens(
            context,
            pieces: pieces,
            glyphs: glyphs[i]!,
            style: style,
            tinted: PlayingVerse.of(context),
            bookmarks: bookmarks,
            onVerseActions: onVerseActions,
          );
          paragraph.addAll(tokens);
      }
    }
    endParagraph();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) SizedBox(height: fontSize * 0.7),
            blocks[i],
          ],
        ],
      ),
    );
  }
}

/// Words set in the middle of a line (the basmala).
class _CenteredWords extends StatelessWidget {
  const _CenteredWords({
    required this.words,
    required this.style,
    required this.width,
  });

  final List<String> words;
  final TextStyle style;
  final double width;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        words.join(' '),
        style: style,
        maxLines: 1,
        softWrap: false,
        textScaler: TextScaler.noScaling,
      ),
    ),
  );
}

double _textWidth(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
