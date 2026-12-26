import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tips/presentation/tip_route.dart';

/// Gives the screens the memory of the tips shown; without one no tip is ever shown.
class TipScope extends InheritedWidget {
  const TipScope({super.key, required this.store, required super.child});

  final TipStore? store;

  static TipStore? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TipScope>()?.store;

  @override
  bool updateShouldNotify(TipScope oldWidget) => oldWidget.store != store;
}

/// A screen that shows the tips of the [TipTarget]s in it: once each, one after the other, when the
/// screen is the one in front and has come to rest.
class TipHost extends StatefulWidget {
  const TipHost({super.key, required this.child});

  final Widget child;

  @override
  State<TipHost> createState() => _TipHostState();
}

class _TipHostState extends State<TipHost> {
  final _targets = <_TipTargetState>{};
  TipStore? _store;
  Timer? _rest;
  bool _inFront = false;
  bool _showing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = TipScope.of(context);
    _inFront =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _wait();
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }

  void _add(_TipTargetState target) {
    _targets.add(target);
    _wait();
  }

  void _remove(_TipTargetState target) => _targets.remove(target);

  bool _isNew(_TipTargetState target) => !_store!.isSeen(target.widget.tip);

  void _wait() {
    _rest?.cancel();
    if (_store == null || !_inFront || _showing || !_targets.any(_isNew)) {
      return;
    }
    _rest = Timer(AppMotion.emphasis, _show);
  }

  Future<void> _show() async {
    if (!mounted) return;
    // Something of the whole app's may lie over this section: the tips wait for the next visit.
    final outer = ModalRoute.of(Navigator.of(context).context);
    if (!(outer?.isCurrent ?? true)) return;
    final targets = _targets.where((t) => _isNew(t) && t.isLaidOut).toList()
      ..sort((a, b) => a.widget.tip.index.compareTo(b.widget.tip.index));
    if (targets.isEmpty) return;
    // Never under a moving finger.
    if (targets.any((t) => t.isMoving)) return _wait();
    _showing = true;
    await Navigator.of(context, rootNavigator: true).push(
      TipRoute(
        steps: [
          for (final target in targets)
            TipStep(
              tip: target.widget.tip,
              target: () => target.mounted ? target.context : null,
              area: target.widget.area,
            ),
        ],
        onSeen: _store!.markSeen,
      ),
    );
    _showing = false;
  }

  @override
  Widget build(BuildContext context) =>
      _TipHostScope(state: this, child: widget.child);
}

class _TipHostScope extends InheritedWidget {
  const _TipHostScope({required this.state, required super.child});

  final _TipHostState state;

  @override
  bool updateShouldNotify(_TipHostScope oldWidget) => oldWidget.state != state;
}

/// What [tip] is about. The screen's [TipHost] lights it up.
class TipTarget extends StatefulWidget {
  const TipTarget({
    super.key,
    required this.tip,
    required this.child,
    this.area,
  });

  final Tip tip;
  final Widget child;

  /// The part of the child to light up, for a child too large to be lit whole.
  final Rect Function(Size size)? area;

  @override
  State<TipTarget> createState() => _TipTargetState();
}

class _TipTargetState extends State<TipTarget> {
  _TipHostState? _host;

  bool get isLaidOut {
    final box = mounted ? context.findRenderObject() : null;
    return box is RenderBox && box.hasSize && !box.size.isEmpty;
  }

  bool get isMoving =>
      Scrollable.maybeOf(context)?.position.isScrollingNotifier.value ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = context
        .dependOnInheritedWidgetOfExactType<_TipHostScope>()
        ?.state;
    if (host == _host) return;
    _host?._remove(this);
    _host = host?.._add(this);
  }

  @override
  void dispose() {
    _host?._remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
