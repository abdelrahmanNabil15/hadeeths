import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

/// Asks the bottom navigation bar to slide away (`visible: false`) or come back. Sent by
/// [HidesBarOnScroll]; the app shell listens for it. Nothing happens where nobody listens.
class BarVisibilityNotification extends Notification {
  const BarVisibilityNotification({required this.visible});

  final bool visible;
}

/// Marks a page where reading matters more than the bar (the mushaf): dragging its content down
/// asks the bar to step aside, dragging it up or reaching the top brings it back. Every other
/// page keeps the bar where it is. Only vertical scrolling counts, so turning pages sideways
/// never moves it.
class HidesBarOnScroll extends StatelessWidget {
  const HidesBarOnScroll({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// False while something else decides about the bar.
  final bool enabled;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          final visible = enabled ? _decide(notification) : null;
          if (visible != null) {
            BarVisibilityNotification(visible: visible).dispatch(context);
          }
          return false;
        },
        child: child,
      );

  static bool? _decide(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical) return null;
    if (notification is UserScrollNotification) {
      return switch (notification.direction) {
        ScrollDirection.reverse when metrics.maxScrollExtent > 0 => false,
        ScrollDirection.forward => true,
        _ => null,
      };
    }
    if (notification is ScrollUpdateNotification &&
        metrics.pixels <= metrics.minScrollExtent) {
      return true;
    }
    return null;
  }
}
