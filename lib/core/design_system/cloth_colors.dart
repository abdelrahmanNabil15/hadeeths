import 'package:flutter/material.dart';

/// The dyed cottons of khayameya, the Egyptian tent appliqué that dresses the Ramadan screens.
/// The ground is the app's own emerald; madder and indigo appear only on these screens.
///
/// Text pairs (ink on cream, madder on the page) are checked in `test/core/cloth_colors_test.dart`.
@immutable
class ClothColors {
  const ClothColors({
    required this.ground,
    required this.groundLight,
    required this.madder,
    required this.indigo,
    required this.leaf,
    required this.ochre,
    required this.cream,
    required this.ink,
    required this.onOchre,
    required this.thread,
    required this.threadEmpty,
  });

  /// The tent itself, and the lighter panels sewn between its ribs.
  final Color ground;
  final Color groundLight;

  final Color madder;
  final Color indigo;
  final Color leaf;
  final Color ochre;
  final Color cream;

  /// Text on [cream].
  final Color ink;

  /// Text on [ochre].
  final Color onOchre;

  /// Progress stitches on the page: sewn, and still to sew.
  final Color thread;
  final Color threadEmpty;

  static const light = ClothColors(
    ground: Color(0xFF0B3F33),
    groundLight: Color(0xFF13513F),
    madder: Color(0xFFA5352A),
    indigo: Color(0xFF23405F),
    leaf: Color(0xFF2F7257),
    ochre: Color(0xFFD9A648),
    cream: Color(0xFFF7ECD3),
    ink: Color(0xFF6E1F18),
    onOchre: Color(0xFF3A1D0A),
    thread: Color(0xFFA5352A),
    threadEmpty: Color(0xFFD9CFB6),
  );

  static const dark = ClothColors(
    ground: Color(0xFF0A2A22),
    groundLight: Color(0xFF103A2E),
    madder: Color(0xFF8E3027),
    indigo: Color(0xFF1F3853),
    leaf: Color(0xFF28604A),
    ochre: Color(0xFFC4963F),
    cream: Color(0xFFE6D9BC),
    ink: Color(0xFF5E1A14),
    onOchre: Color(0xFF2B1407),
    thread: Color(0xFFE07A63),
    threadEmpty: Color(0xFF3A463F),
  );

  static ClothColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
