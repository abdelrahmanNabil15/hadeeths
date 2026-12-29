import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';

class _Counting extends CustomPainter {
  const _Counting(this.color, this.draws);

  final Color color;
  final List<Color> draws;

  @override
  void paint(Canvas canvas, Size size) {
    draws.add(color);
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Counting old) => old.color != color;
}

void main() {
  final draws = <Color>[];
  setUp(draws.clear);

  Future<void> pump(WidgetTester tester, Color color, {double width = 40}) =>
      tester.pumpWidget(
        Center(
          child: SizedBox(
            width: width,
            height: 20,
            child: StillPaint(painter: _Counting(color, draws)),
          ),
        ),
      );

  testWidgets('draws once, however often the screen around it repaints', (
    tester,
  ) async {
    await pump(tester, Colors.red);
    for (var i = 0; i < 3; i++) {
      tester.renderObject(find.byType(CustomPaint)).markNeedsPaint();
      await tester.pump();
    }
    await pump(tester, Colors.red);
    expect(draws, [Colors.red]);
  });

  testWidgets('draws again when the picture or its size changes', (
    tester,
  ) async {
    await pump(tester, Colors.red);
    await pump(tester, Colors.blue);
    await pump(tester, Colors.blue, width: 60);
    expect(draws, [Colors.red, Colors.blue, Colors.blue]);
  });

  testWidgets('draws again when the app comes back to the screen', (
    tester,
  ) async {
    await pump(tester, Colors.red);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(draws, hasLength(2));
  });
}
