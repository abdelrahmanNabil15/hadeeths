import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_table.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final (name, cloth, scheme) in [
    ('light', ClothColors.light, AppPalette.light),
    ('dark', ClothColors.dark, AppPalette.dark),
  ]) {
    test('cloth text reaches 4.5:1 ($name)', () {
      expect(_contrast(cloth.ink, cloth.cream), greaterThanOrEqualTo(4.5));
      expect(_contrast(cloth.cream, cloth.madder), greaterThanOrEqualTo(4.5));
      expect(_contrast(cloth.cream, cloth.leaf), greaterThanOrEqualTo(4.5));
      expect(_contrast(cloth.onOchre, cloth.ochre), greaterThanOrEqualTo(4.5));
      expect(_contrast(cloth.cream, cloth.ground), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(cloth.thread, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
    });
    test('table and panel text reaches 4.5:1 ($name)', () {
      final page = scheme.surface;
      final striped = Color.alphaBlend(
        scheme.onSurface.withValues(alpha: 0.04),
        page,
      );
      for (final paper in [page, striped]) {
        for (final ink in [
          imsakiyaFajrColor(scheme.brightness),
          imsakiyaMaghribColor(scheme.brightness),
        ]) {
          expect(_contrast(ink, paper), greaterThanOrEqualTo(4.5));
        }
      }
      expect(_contrast(cloth.cream, cloth.indigo), greaterThanOrEqualTo(4.5));
      expect(_contrast(cloth.ochre, cloth.ground), greaterThanOrEqualTo(4.5));
    });

    test('sewn stitches stand out from empty ones ($name)', () {
      expect(
        _contrast(cloth.thread, cloth.threadEmpty),
        greaterThanOrEqualTo(3),
      );
    });
  }
}
