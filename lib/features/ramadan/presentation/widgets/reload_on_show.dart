import 'package:flutter/material.dart';

/// Calls [reload] when the widget's tab is shown and when the app comes back, so what depends on
/// the date is right after a new day.
mixin ReloadOnShow<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  bool _shown = false;

  void reload();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) reload();
    _shown = shown;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
