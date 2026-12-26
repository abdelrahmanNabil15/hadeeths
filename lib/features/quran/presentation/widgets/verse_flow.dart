import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';
import 'package:mynewapp/features/quran/presentation/widgets/ayah_marker.dart';
import 'package:mynewapp/features/quran/presentation/widgets/playing_verse.dart';
import 'package:mynewapp/features/quran/presentation/widgets/riwaya_words.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_paragraph.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The opening line the source file puts at the start of verse 1 of most suras, taken from the
/// file's own first verse (al-Fatihah 1:1). Null when [sura] has none: al-Fatihah shows it as its
/// first verse, and at-Tawbah does not begin with it.
String? leadingBasmala(QuranText text, int sura) {
  if (sura == 1) return null;
  final first = text.sura(sura).first.text;
  final basmala = text.sura(1).first.text;
  return first.startsWith('$basmala ') ? basmala : null;
}

/// The verses of a sura as one continuous, justified paragraph, each verse ending with its number in
/// a rosette, as in a printed mushaf. Every verse's text is exactly as in the source; the numbers are
/// drawn after it, never in it. Long-press a verse (or its number) for its actions.
class VerseFlow extends StatefulWidget {
  const VerseFlow({
    super.key,
    required this.verses,
    required this.style,
    required this.bookmarks,
    required this.onVerseActions,
    this.skipFromFirst = '',
    this.markerStyle = AyahMarkerStyle.rosette,
    this.riwaya,
  });

  final List<Verse> verses;
  final TextStyle style;
  final List<VerseRef> bookmarks;

  /// How the verse-number marker is drawn; see [AyahMarkerStyle].
  final AyahMarkerStyle markerStyle;

  final void Function(Verse verse) onVerseActions;

  /// Shows the words and the numbers of this reading in the places of [verses]; the verses'
  /// own when null. [style] must be in its font.
  final RiwayaText? riwaya;

  /// A start of the first verse that is shown elsewhere (the opening line, set above the page).
  final String skipFromFirst;

  @override
  State<VerseFlow> createState() => _VerseFlowState();
}

/// A tap on a word, which leaves the long press to the verse it is in.
class _WordTap extends TapGestureRecognizer {
  _WordTap(this.verse);

  final LongPressGestureRecognizer verse;

  @override
  void addPointer(PointerDownEvent event) {
    super.addPointer(event);
    verse.addPointer(event);
  }
}

class _VerseFlowState extends State<VerseFlow> {
  late final List<LongPressGestureRecognizer> _recognizers = [
    for (final _ in widget.verses) LongPressGestureRecognizer(),
  ];

  /// By the verse and the word.
  final _words = <(int, int), _WordTap>{};

  @override
  void dispose() {
    for (final word in _words.values) {
      word.dispose();
    }
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  /// The words of a part of verse [i], those that differ from Hafs in colour. [first] is the number,
  /// in the verse's place, of its first word.
  List<InlineSpan> _coloured(
    BuildContext context,
    RiwayaWords shown,
    int i,
    VerseRef place,
    String text,
    int first,
    Map<int, WordDifference> differences,
  ) {
    final spans = <InlineSpan>[];
    var plain = '';
    var index = first;
    void add(String text, {_WordTap? tap, TextStyle? style}) {
      if (text.isEmpty) return;
      spans.add(
        TextSpan(text: text, recognizer: tap ?? _recognizers[i], style: style),
      );
    }

    for (final (n, token) in text.split(' ').indexed) {
      if (n > 0) plain += ' ';
      final word = WordDifference.isWord(token) ? differences[index++] : null;
      if (word == null) {
        plain += token;
        continue;
      }
      add(plain);
      plain = '';
      final colour = RiwayaWords.colourOf(context, word.change);
      add(
        token,
        tap: (_words[(i, word.word)] ??= _WordTap(_recognizers[i]))
          ..onTap = () => shown.onWord(place, word),
        style: TextStyle(
          color: colour,
          backgroundColor: shown.chosen == (place, word.word)
              ? colour.withValues(alpha: 0.18)
              : null,
        ),
      );
    }
    add(plain);
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final fontSize = widget.style.fontSize ?? 24;
    // Inline widgets do not follow the text scale by themselves.
    final markerSize = MediaQuery.textScalerOf(context).scale(fontSize) * 0.95;
    final playing = PlayingVerse.of(context);
    final shown = RiwayaWords.maybeOf(context);
    final spans = <InlineSpan>[];
    for (var i = 0; i < widget.verses.length; i++) {
      final verse = widget.verses[i];
      final place = VerseRef(verse.sura, verse.number);
      final marked = widget.bookmarks.contains(place);
      final parts =
          widget.riwaya?.partsOf(place) ??
          [
            RiwayaPart(
              i == 0 && widget.skipFromFirst.isNotEmpty
                  ? verse.text.substring(widget.skipFromFirst.length).trimLeft()
                  : verse.text,
              verse.number,
            ),
          ];
      _recognizers[i].onLongPress = () => widget.onVerseActions(verse);
      final differences = <int, WordDifference>{
        if (shown != null)
          for (final word
              in widget.riwaya?.differencesOf(place) ??
                  const <WordDifference>[])
            word.word: word,
      };
      var wordsBefore = 0;
      for (final part in parts) {
        final RiwayaPart(:words, :number) = part;
        spans.add(
          TextSpan(
            text: differences.isEmpty ? words : null,
            recognizer: differences.isEmpty ? _recognizers[i] : null,
            children: differences.isEmpty
                ? null
                : _coloured(
                    context,
                    shown!,
                    i,
                    place,
                    words,
                    wordsBefore,
                    differences,
                  ),
            style: VerseRef(verse.sura, part.ofVerse!) == playing
                ? TextStyle(backgroundColor: PlayingVerse.tint(context))
                : marked
                ? TextStyle(
                    backgroundColor: colors.goldSoft.withValues(alpha: 0.5),
                  )
                : null,
          ),
        );
        wordsBefore += WordDifference.wordsOf(words).length;
        if (number == null) {
          // This reading's verse goes on in the next one's place.
          spans.add(const TextSpan(text: ' '));
          continue;
        }
        spans
          // A non-breaking space keeps the number on the line of the verse's last word.
          ..add(const TextSpan(text: ' '))
          ..add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Semantics(
                label: l10n.quranVerseLabel(context.digits.format(number)),
                onLongPressHint: marked
                    ? l10n.quranBookmarkRemove
                    : l10n.quranBookmarkAdd,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => widget.onVerseActions(verse),
                  child: AyahMarker(
                    style: widget.markerStyle,
                    number: number,
                    bookmarked: marked,
                    size: markerSize,
                  ),
                ),
              ),
            ),
          )
          ..add(const TextSpan(text: ' '));
      }
    }
    return VerseParagraph(
      text: TextSpan(
        children: spans,
        style: DefaultTextStyle.of(context).style.merge(widget.style),
      ),
      textAlign: TextAlign.justify,
      textScaler: MediaQuery.textScalerOf(context),
    );
  }
}
