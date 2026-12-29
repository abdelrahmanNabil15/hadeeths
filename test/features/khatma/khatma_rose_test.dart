import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_rose.dart';

void main() {
  /// The pixels of the flower as Home shows it.
  Future<List<int>> draw(
    WidgetTester tester,
    ThemeData theme,
    List<double> juz,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: KhatmaRose(size: 50, juz: juz),
          ),
        ),
      ),
    );
    final pixels = await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return data!.buffer.asUint32List().toList();
    });
    return pixels!;
  }

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('a first page already colours its petal ($name)', (
      tester,
    ) async {
      final empty = await draw(tester, theme, const []);
      final started = await draw(tester, theme, const [1 / 21]);
      var changed = 0;
      for (var i = 0; i < empty.length; i++) {
        if (empty[i] != started[i]) changed++;
      }
      // The petal is about 4 by 10 dp, which is 100 pixels or more here.
      expect(changed, greaterThan(80));
    });
  }

  test('a petal grows with every page and is full only with its juz', () {
    expect(KhatmaRose.fill(0), 0);
    expect(KhatmaRose.fill(1), 1);
    var last = 0.0;
    for (var page = 1; page < 20; page++) {
      final now = KhatmaRose.fill(page / 20);
      expect(now, greaterThan(last));
      expect(now, lessThan(1));
      last = now;
    }
  });
}
