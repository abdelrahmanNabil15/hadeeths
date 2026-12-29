import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/platform/review_gateway.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/features/app_update/domain/update_gateway.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Shows [child] normally, and a full-screen "update required" page instead once [gateway] says
/// this build is too old. The check runs when the app opens and each time it comes back to the
/// foreground; until it answers (and whenever it cannot), the app is shown, never held back.
class ForceUpdateGate extends StatefulWidget {
  const ForceUpdateGate({
    super.key,
    required this.gateway,
    required this.store,
    required this.child,
  });

  final UpdateGateway gateway;

  /// Opens the app's page in the store.
  final ReviewGateway store;
  final Widget child;

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate>
    with WidgetsBindingObserver {
  bool _required = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    final required = await widget.gateway.updateRequired();
    if (mounted && required != _required) setState(() => _required = required);
  }

  @override
  Widget build(BuildContext context) {
    if (!_required) return widget.child;
    return PopScope(
      canPop: false,
      child: _ForceUpdatePage(store: widget.store),
    );
  }
}

class _ForceUpdatePage extends StatelessWidget {
  const _ForceUpdatePage({required this.store});

  final ReviewGateway store;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  Icons.system_update_rounded,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.updateRequiredTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.updateRequiredBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (store.canOpenStoreListing)
                  FilledButton(
                    onPressed: store.openStoreListing,
                    child: Text(l10n.updateRequiredButton),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
