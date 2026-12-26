// Renders every drawn icon for visual review (not part of the normal test run).
//
//   flutter test test_screens/icons_test.dart
//
// The sheet lands in `build/screens/icons/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/line_glyphs.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('icons ${dark ? 'dark' : 'light'}', (tester) async {
      tester.view.physicalSize = const Size(1500, 1240);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final drawn = <LineGlyph>{};
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final scheme = Theme.of(context).colorScheme;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final glyph in ArtGlyph.values)
                      ArtIcon(glyph, size: 58),
                    for (final glyph in ArtGlyph.values)
                      ArtIcon(
                        glyph,
                        size: 58,
                        mono: scheme.onSurface.withValues(alpha: 0.6),
                      ),
                    for (final glyph in ArtGlyph.values)
                      ArtIcon(glyph, size: 28),
                    for (final MapEntry(key: icon, value: glyph)
                        in lineGlyphs.entries)
                      if (drawn.add(glyph))
                        AppIcon(icon, size: 40, color: scheme.primary),
                  ],
                );
              },
            ),
          ),
        ),
      );
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      await tester.runAsync(() async {
        final image = await layer.toImage(
          Offset.zero & tester.view.physicalSize,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/screens/icons/set_${dark ? 'dark' : 'light'}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
