import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// A verse as it is said: its words exactly as in the source, its number, and when it is heard.
class VerseSpeech extends Equatable {
  const VerseSpeech({
    required this.number,
    required this.words,
    this.length,
    this.times,
  });

  final int number;

  /// Between spaces, pause marks included.
  final List<String> words;

  /// How long its recording is, in seconds; null when nobody recites.
  final double? length;

  /// When each spoken word is heard, in seconds from the start of the recording. Null, or of another
  /// count than the words, when the source has no times: they are then shared out by length.
  final List<(double, double)>? times;

  @override
  List<Object?> get props => [number, words, length, times];
}

/// A word on the screen, with the pause marks after it, or a verse's number.
class VideoWord extends Equatable {
  const VideoWord({
    required this.text,
    required this.verse,
    required this.from,
    required this.to,
    this.isNumber = false,
  });

  /// Empty for a number: the painter writes it as its font does.
  final String text;
  final int verse;
  final double from;
  final double to;
  final bool isNumber;

  @override
  List<Object?> get props => [text, verse, from, to, isNumber];
}

/// The words on the screen together.
class VideoPage extends Equatable {
  const VideoPage({required this.words, required this.from, required this.to});

  final List<VideoWord> words;
  final double from;
  final double to;

  @override
  List<Object?> get props => [words, from, to];
}

/// What is on the screen when. Nothing of a verse is ever left out: a long one goes on over more
/// pages, turned at a pause mark where there is one.
class VerseTimeline extends Equatable {
  const VerseTimeline({
    required this.pages,
    required this.voices,
    required this.duration,
  });

  final List<VideoPage> pages;

  /// When each verse's recording begins.
  final List<double> voices;
  final double duration;

  /// The picture alone before the first word, and after the last.
  static const lead = 1.1;
  static const tail = 1.9;

  /// The breath between two recordings.
  static const gap = 0.25;

  /// The same when nobody recites, for the eyes.
  static const _silentGap = 0.9;

  /// How long a letter stands when nobody recites.
  static const _silentLetter = 0.115;

  static final _pause = RegExp(r'^[\u06D6-\u06DC\u06DE\u06E9]+$');
  static final _stop = RegExp(r'[\u06D6-\u06DB]$');
  static final _marks = RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED]');
  static const _madd = '\u0653';

  /// [words] with each pause mark that stands alone put back on the word before it.
  static List<String> spoken(List<String> words) {
    final out = <String>[];
    for (final word in words) {
      if (out.isNotEmpty && _pause.hasMatch(word)) {
        out.last = '${out.last} $word';
      } else {
        out.add(word);
      }
    }
    return out;
  }

  static int letters(String word) =>
      word.replaceAll(_marks, '').replaceAll(' ', '').length;

  /// How long a word takes to say, against others: a lengthened letter counts for four.
  static double _weight(String word) =>
      1.5 + letters(word) + 4.0 * _madd.allMatches(word).length;

  /// Lays out [verses] with at most about [capacity] letters on a page.
  factory VerseTimeline.of(List<VerseSpeech> verses, {int capacity = 46}) {
    final words = <VideoWord>[];
    final voices = <double>[];
    var at = lead;
    var breath = gap;
    for (final verse in verses) {
      final said = spoken(verse.words);
      voices.add(at);
      final weights = [for (final word in said) _weight(word)];
      final total = weights.fold(0.0, (sum, w) => sum + w);
      final length = verse.length ?? math.max(1.6, total * _silentLetter);
      final times = verse.times?.length == said.length ? verse.times : null;
      var passed = 0.0;
      for (var i = 0; i < said.length; i++) {
        // A recording begins and ends with a little silence.
        final edge = verse.length == null ? 0.0 : math.min(0.15, length * 0.05);
        final room = length - 2 * edge;
        final from = times?[i].$1 ?? edge + room * passed / total;
        passed += weights[i];
        final to = times?[i].$2 ?? edge + room * passed / total;
        words.add(
          VideoWord(
            text: said[i],
            verse: verse.number,
            from: at + from.clamp(0, length),
            to: at + to.clamp(0, length),
          ),
        );
      }
      final last = words.last;
      words.add(
        VideoWord(
          text: '',
          verse: verse.number,
          from: math.max(last.from, last.to - 0.6),
          to: last.to,
          isNumber: true,
        ),
      );
      breath = verse.length == null ? _silentGap : gap;
      at += length + breath;
    }
    final duration = at - breath + tail;
    final pages = _pages(words, capacity);
    return VerseTimeline(
      voices: voices,
      duration: duration,
      pages: [
        for (final (i, page) in pages.indexed)
          VideoPage(
            words: page,
            from: i == 0 ? 0 : _turn(pages[i - 1], page),
            to: i + 1 < pages.length ? _turn(page, pages[i + 1]) : duration,
          ),
      ],
    );
  }

  /// The new page comes just before its first word.
  static double _turn(List<VideoWord> before, List<VideoWord> after) =>
      math.max(before.first.from + 0.2, after.first.from - 0.1);

  static List<List<VideoWord>> _pages(List<VideoWord> words, int capacity) {
    int size(Iterable<VideoWord> of) =>
        of.fold(0, (sum, w) => sum + (w.isNumber ? 2 : letters(w.text) + 1));
    final verses = <List<VideoWord>>[];
    for (final word in words) {
      if (verses.isEmpty || verses.last.last.verse != word.verse) {
        verses.add([]);
      }
      verses.last.add(word);
    }
    final pages = <List<VideoWord>>[];
    for (final verse in verses) {
      final parts = _split(verse, (size(verse) / capacity).ceil(), size);
      // Short verses that follow each other share a page.
      if (pages.isNotEmpty &&
          parts.length == 1 &&
          size(pages.last) + size(verse) <= capacity * 0.75) {
        pages.last.addAll(verse);
      } else {
        pages.addAll(parts);
      }
    }
    return pages;
  }

  /// [verse] in [count] parts of about one size, cut at the pause mark nearest to each even cut.
  static List<List<VideoWord>> _split(
    List<VideoWord> verse,
    int count,
    int Function(Iterable<VideoWord>) size,
  ) {
    if (count < 2) return [List.of(verse)];
    final total = size(verse);
    final cuts = <int>{0, verse.length};
    for (var part = 1; part < count; part++) {
      final target = total * part / count;
      var best = 0;
      var cost = double.infinity;
      var before = 0;
      // The number never stands alone on a page.
      for (var i = 1; i < verse.length - 1; i++) {
        before += size([verse[i - 1]]);
        final off = (before - target).abs() / (total / count);
        final price = off + (_stop.hasMatch(verse[i - 1].text) ? 0 : 0.35);
        if (price < cost) {
          cost = price;
          best = i;
        }
      }
      if (best > 0) cuts.add(best);
    }
    final at = cuts.toList()..sort();
    return [
      for (var i = 0; i + 1 < at.length; i++) verse.sublist(at[i], at[i + 1]),
    ];
  }

  /// The page on the screen at [t].
  int pageAt(double t) {
    for (var i = pages.length - 1; i > 0; i--) {
      if (t >= pages[i].from) return i;
    }
    return 0;
  }

  Iterable<VideoWord> get words => pages.expand((page) => page.words);

  @override
  List<Object?> get props => [pages, voices, duration];
}
