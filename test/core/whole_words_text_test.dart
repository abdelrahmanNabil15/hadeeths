import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/widgets/whole_words_text.dart';

void main() {
  const style = TextStyle(fontSize: 20);

  Future<RenderParagraph> show(WidgetTester tester, double width) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const WholeWordsText('One preparation', style: style),
            ),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderParagraph>(find.byType(RichText));
  }

  testWidgets('a word too wide for the room is made smaller, not broken', (
    tester,
  ) async {
    final text = await show(tester, 120);
    expect(text.text.style!.fontSize, lessThan(20));
    expect(text.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(120));
  });

  testWidgets('with room for every word the size is kept', (tester) async {
    expect((await show(tester, 260)).text.style!.fontSize, 20);
  });
}
