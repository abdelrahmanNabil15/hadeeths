import 'package:flutter/widgets.dart';

/// What the mushaf reader tells a [ReaderCompanion], and what the companion can ask of it.
class ReaderPlace {
  const ReaderPlace({
    required this.page,
    required this.focused,
    required this.setFocused,
    required this.setShown,
    required this.goTo,
  });

  /// The page in front of the reader.
  final int page;

  /// Whether the page is shown with nothing around it.
  final bool focused;
  final ValueChanged<bool> setFocused;

  /// The companion says whether it has something to show. While it does, it takes the place of
  /// the app's navigation bar.
  final ValueChanged<bool> setShown;

  /// Turns to a page.
  final ValueChanged<int> goTo;
}

/// Something that goes along with reading the mushaf (the khatma), built for the page being read.
/// It is at most [ReaderCompanionScope.height] tall.
typedef ReaderCompanion = Widget Function(ReaderPlace place);

/// Offers a [ReaderCompanion] to the mushaf reader, which knows nothing else about it.
class ReaderCompanionScope extends InheritedWidget {
  const ReaderCompanionScope({
    super.key,
    required this.companion,
    required super.child,
  });

  final ReaderCompanion? companion;

  static const height = 62.0;

  static ReaderCompanion? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ReaderCompanionScope>()
      ?.companion;

  @override
  bool updateShouldNotify(ReaderCompanionScope old) =>
      (old.companion == null) != (companion == null);
}
