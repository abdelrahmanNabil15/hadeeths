import 'package:flutter/material.dart';
import 'package:mynewapp/core/widgets/animated_state_switcher.dart';
import 'package:mynewapp/features/onboarding/presentation/pages/first_run_page.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';

/// Opens the first run before the app while no prayer place is saved: a new install, or after
/// "Delete all my data". Once a place is saved the app opens directly, as before.
class FirstRunGate extends StatefulWidget {
  const FirstRunGate({super.key, required this.services, required this.child});

  /// The prayer services; null when the first run is not offered (the prayer section is off, or
  /// in tests that open the app directly).
  final PrayerServices? services;

  /// The app itself.
  final Widget child;

  @override
  State<FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<FirstRunGate> {
  /// Null while the saved place is being read.
  bool? _firstRun;

  @override
  void initState() {
    super.initState();
    final services = widget.services;
    if (services == null) {
      _firstRun = false;
      return;
    }
    services.preferences.load().then((saved) {
      if (mounted) setState(() => _firstRun = !saved.isSetUp);
    });
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    return AnimatedStateSwitcher(
      child: switch (_firstRun) {
        null => ColoredBox(
          key: const ValueKey('checking'),
          color: Theme.of(context).scaffoldBackgroundColor,
          child: const SizedBox.expand(),
        ),
        true when services != null => FirstRunPage(
          key: const ValueKey('first-run'),
          services: services,
          onDone: () => setState(() => _firstRun = false),
        ),
        _ => KeyedSubtree(key: const ValueKey('app'), child: widget.child),
      },
    );
  }
}
