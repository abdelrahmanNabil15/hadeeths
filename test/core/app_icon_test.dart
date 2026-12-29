import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/line_glyphs.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      theme: AppTheme.light(),
      home: Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    );

LineGlyphPainter _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(AppIcon),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((w) => w.painter)
    .whereType<LineGlyphPainter>()
    .single;

void main() {
  test('every drawing parses and stays on its 24-unit grid', () {
    for (final glyph in lineGlyphs.values) {
      for (final part in [?glyph.line, ?glyph.fill, ?glyph.cut]) {
        // Arcs report the box of their control points, a little outside the line.
        final bounds = svgPath(part).getBounds();
        expect(bounds.isEmpty && bounds.longestSide == 0, isFalse);
        expect(bounds.left, greaterThanOrEqualTo(-1), reason: part);
        expect(bounds.top, greaterThanOrEqualTo(-1), reason: part);
        expect(bounds.right, lessThanOrEqualTo(25), reason: part);
        expect(bounds.bottom, lessThanOrEqualTo(25), reason: part);
      }
    }
  });

  test('screens use the drawn icon, not the Material one', () {
    final plain = RegExp(r'(?<![A-Za-z_])Icon\(');
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            plain.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(found, isEmpty);
  });

  testWidgets('a pointing icon turns round in Arabic', (tester) async {
    const icon = AppIcon(Icons.chevron_right_rounded);
    await tester.pumpWidget(_host(icon));
    expect(_painter(tester).mirrored, isFalse);
    await tester.pumpWidget(_host(icon, direction: TextDirection.rtl));
    expect(_painter(tester).mirrored, isTrue);
  });

  testWidgets('it takes the size, the colour and the label of an Icon', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const IconTheme(
          data: IconThemeData(size: 30, color: Color(0xFF123456)),
          child: AppIcon(Icons.search, semanticLabel: 'Find'),
        ),
      ),
    );
    expect(tester.getSize(find.byIcon(Icons.search)), const Size.square(30));
    expect(_painter(tester).color, const Color(0xFF123456));
    expect(find.bySemanticsLabel('Find'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('it keeps its size inside a text field', (tester) async {
    await tester.pumpWidget(
      _host(
        const Material(
          child: TextField(
            decoration: InputDecoration(prefixIcon: AppIcon(Icons.search)),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is LineGlyphPainter,
        ),
      ),
      const Size.square(24),
    );
  });

  testWidgets('an icon without a drawing falls back to the Material one', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const AppIcon(Icons.abc)));
    expect(tester.takeException(), isNull);
    expect(find.byType(RichText), findsOneWidget);
  });

  testWidgets('every illustrated icon draws in colour and as a cut-out', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Wrap(
          children: [
            for (final glyph in ArtGlyph.values) ...[
              ArtIcon(glyph),
              ArtIcon(glyph, mono: const Color(0x99000000)),
            ],
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
