import 'package:flutter/widgets.dart';

/// Room for whatever covers the bottom of the screen.
///
/// The navigation bar floats over the sections, so a page's content runs under it and the
/// space it takes arrives as the bottom of `MediaQuery.padding` (with the system's own inset).
/// A scroll view given its own padding ignores that padding, so its last row would end up
/// behind the bar; adding it here lets that row scroll clear of the bar.
extension BottomInsetPadding on EdgeInsets {
  EdgeInsets withBottomInset(BuildContext context) =>
      copyWith(bottom: bottom + MediaQuery.paddingOf(context).bottom);
}
