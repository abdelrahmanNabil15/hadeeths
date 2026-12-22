import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_line_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_page_frame_decoration.dart';

/// How a fifteen-line page lies on the screen: a sheet laid out in its own units, then scaled
/// whole to the room it has. With the page alone on the screen ([full] 1) the sheet is as tall as
/// that room, its lines further apart, and its last row has room for [button] beside the number.
class MushafSheet {
  const MushafSheet({required this.framed, required this.room});

  final bool framed;

  /// The room for the sheet, inside [margin].
  final Size room;

  /// The width the lines are laid out at.
  static const lineWidth = 360.0;
  static const _gap = AppSpacing.sm;
  static const _numberRow = 36.0;

  /// The space round the sheet.
  static const margin = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.sm,
  );

  /// The side of the round button in the last row, on the screen.
  static const button = 48.0;

  double get _frame => framed ? MushafPageFrame.defaultMargin : 0;
  double get width => lineWidth + 2 * _frame;

  /// Everything but the number's row, at its least.
  double get _body =>
      lineWidth * MushafLinePage.lineHeightFactor * 15 + _gap + 2 * _frame;

  /// The scale with the page alone: across the room, or less where the room is short.
  double get fullScale => math.max(
    0.01,
    [
      room.width / width,
      (room.height - button) / _body,
      room.height / (_body + _numberRow),
    ].reduce(math.min),
  );

  double numberRow(double full) =>
      lerpDouble(_numberRow, math.max(_numberRow, button / fullScale), full)!;

  double height(double full) {
    final least = _body + numberRow(full);
    final tall = room.height / (room.width / width);
    return least + math.max(0, tall - least) * full;
  }

  /// Where [button] lies with the page alone, from the room's leading and bottom edges.
  Offset get buttonInset => Offset(
    (room.width - width * fullScale) / 2 + _frame * fullScale + AppSpacing.xs,
    _frame * fullScale,
  );
}
