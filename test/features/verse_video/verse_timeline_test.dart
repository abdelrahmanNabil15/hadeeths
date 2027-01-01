import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';

void main() {
  const stop = '\u06DA';

  test('a pause mark standing alone goes back to the word before it', () {
    expect(VerseTimeline.spoken(['one', stop, 'two']), ['one $stop', 'two']);
  });

  test('given times are kept, counted from where the recording begins', () {
    final timeline = VerseTimeline.of(const [
      VerseSpeech(
        number: 1,
        words: ['aa', 'bb'],
        length: 2,
        times: [(0.2, 0.9), (0.9, 1.8)],
      ),
      VerseSpeech(number: 2, words: ['cc'], length: 3),
    ]);
    expect(timeline.voices, [
      VerseTimeline.lead,
      VerseTimeline.lead + 2 + VerseTimeline.gap,
    ]);
    final words = timeline.words.toList();
    expect(words.first.from, closeTo(VerseTimeline.lead + 0.2, 1e-9));
    expect(words[1].to, closeTo(VerseTimeline.lead + 1.8, 1e-9));
    expect(
      timeline.duration,
      closeTo(
        VerseTimeline.lead + 2 + VerseTimeline.gap + 3 + VerseTimeline.tail,
        1e-9,
      ),
    );
  });

  test('times of another count are left, and the words share the length', () {
    final timeline = VerseTimeline.of(const [
      VerseSpeech(
        number: 1,
        words: ['aa', 'bbbbbbbb'],
        length: 4,
        times: [(0, 1)],
      ),
    ]);
    final [a, b, number] = timeline.words.toList();
    expect(a.to, closeTo(b.from, 1e-9));
    expect(b.to - b.from, greaterThan(a.to - a.from));
    expect(number.isNumber, isTrue);
  });

  test('a long verse goes over pages with every word, in order', () {
    final words = [
      for (var i = 0; i < 40; i++) i == 13 ? 'word$i$stop' : 'word$i',
    ];
    final timeline = VerseTimeline.of([VerseSpeech(number: 7, words: words)]);
    expect(timeline.pages.length, greaterThan(3));
    expect([
      for (final word in timeline.words)
        if (!word.isNumber) word.text,
    ], words);
    // The number ends the last page, and never stands there alone.
    expect(timeline.pages.last.words.last.isNumber, isTrue);
    expect(timeline.pages.last.words.length, greaterThan(1));
    for (var i = 1; i < timeline.pages.length; i++) {
      expect(timeline.pages[i].from, timeline.pages[i - 1].to);
      expect(timeline.pageAt(timeline.pages[i].from), i);
    }
    expect(
      timeline.pages.any((p) => p.words.last.text == 'word13$stop'),
      isTrue,
    );
  });

  test('short verses share a page', () {
    final timeline = VerseTimeline.of(const [
      VerseSpeech(number: 1, words: ['aa', 'bb']),
      VerseSpeech(number: 2, words: ['cc', 'dd']),
    ]);
    expect(timeline.pages, hasLength(1));
    expect(timeline.pageAt(0), 0);
  });
}
