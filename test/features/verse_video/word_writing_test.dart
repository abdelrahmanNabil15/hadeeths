import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/verse_video/domain/verse_timeline.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/word_layer.dart';

void main() {
  test('every word is written, to its last sign, before its page turns', () {
    for (final length in [null, 14.0, 30.0]) {
      final timeline = VerseTimeline.of([
        VerseSpeech(
          number: 1,
          words: List.filled(24, 'placeholder'),
          length: length,
        ),
      ], capacity: 46);
      expect(timeline.pages.length, greaterThan(1));
      for (final page in timeline.pages) {
        // A page begins to leave this long before its end.
        final leaving = page.to - 0.28;
        for (final word in page.words.where((w) => !w.isNumber)) {
          expect(
            WordLayer.written(word, leaving),
            greaterThanOrEqualTo(1),
            reason: 'length $length, word ${word.from} to ${word.to}',
          );
        }
      }
    }
  });
}
