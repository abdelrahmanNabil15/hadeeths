import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';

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
      expect(_contrast(cloth.cream, cloth.ground), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(cloth.thread, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
    });
    test('sewn stitches stand out from empty ones ($name)', () {
      expect(
        _contrast(cloth.thread, cloth.threadEmpty),
        greaterThanOrEqualTo(3),
      );
    });
  }
}
