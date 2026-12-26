import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Right-to-left text with a widget after each verse, each in its own place.
///
/// The engine lists the places of a line's widgets from left to right, and Flutter gives them out
/// in the order of the text: with two verses ending on a line, each got the other's number.
class VerseParagraph extends RichText {
  VerseParagraph({
    super.key,
    required super.text,
    super.textAlign,
    super.textScaler,
    super.locale,
  }) : super(textDirection: TextDirection.rtl);

  @override
  RenderParagraph createRenderObject(BuildContext context) =>
      _RenderVerseParagraph(
        text,
        textAlign: textAlign,
        textDirection: TextDirection.rtl,
        textScaler: textScaler,
        locale: locale ?? Localizations.maybeLocaleOf(context),
      );
}

class _RenderVerseParagraph extends RenderParagraph {
  _RenderVerseParagraph(
    super.text, {
    super.textAlign,
    required super.textDirection,
    super.textScaler,
    super.locale,
  });

  @override
  void performLayout() {
    super.performLayout();
    final places = <Rect>[];
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final offset = (child.parentData! as TextParentData).offset;
      if (offset == null) return;
      places.add(offset & child.size);
    }
    // The widgets are all of one size, so those of a line are level with each other.
    places.sort((a, b) {
      final down = a.top - b.top;
      return down.abs() > a.height / 2
          ? down.sign.toInt()
          : b.left.compareTo(a.left);
    });
    positionInlineChildren([
      for (final place in places)
        TextBox.fromLTRBD(
          place.left,
          place.top,
          place.right,
          place.bottom,
          TextDirection.rtl,
        ),
    ]);
  }
}
