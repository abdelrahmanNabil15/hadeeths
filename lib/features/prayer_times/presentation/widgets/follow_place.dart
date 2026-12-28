import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/permissions/permission_flow.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/features/prayer_times/domain/place_follower.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Saves the answer; when the phone does not allow the location, says so instead.
Future<void> _choose(
  BuildContext context,
  PrayerServices services, {
  required bool follow,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final outcome = await services.follower.choose(follow: follow);
  if (outcome == PermissionOutcome.granted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          outcome == PermissionOutcome.needsSettings
              ? l10n.locationNeedsSettings
              : l10n.locationDenied,
        ),
      ),
    );
}

/// Asked once on Home of a user whose location was read before the app could update it: that was
/// agreed to as a single reading, so it is not read again without a yes.
class FollowPlaceCard extends StatelessWidget {
  const FollowPlaceCard({super.key, required this.services});

  final PrayerServices services;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.followPlaceAsk,
              style: TextStyle(
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.followPlaceAskBody,
            style: TextStyle(
              fontSize: AppTextSize.meta,
              height: AppLineHeight.body,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: () => _choose(context, services, follow: true),
                child: Text(l10n.followPlaceYes),
              ),
              TextButton(
                onPressed: () => _choose(context, services, follow: false),
                child: Text(l10n.followPlaceNo),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The switch in Settings; only there while the place is the phone's own (a chosen city stays).
class FollowPlaceSection extends StatefulWidget {
  const FollowPlaceSection({super.key, required this.services});

  final PrayerServices services;

  @override
  State<FollowPlaceSection> createState() => _FollowPlaceSectionState();
}

class _FollowPlaceSectionState extends State<FollowPlaceSection> {
  late final StreamSubscription<PlaceChange> _changes;
  PrayerPreferences? _saved;

  @override
  void initState() {
    super.initState();
    _changes = widget.services.follower.changes.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final saved = await widget.services.preferences.load();
    if (mounted) setState(() => _saved = saved);
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    if (saved == null || !saved.canFollowPlace) return const SizedBox.shrink();
    final l10n = context.l10n;
    return SettingsSection(
      title: l10n.prayerTimesTitle,
      children: [
        SettingsSwitchRow(
          icon: Icons.my_location,
          title: l10n.followPlaceTitle,
          subtitle: l10n.followPlaceHint,
          value: saved.followsPlace,
          onChanged: (on) => _choose(context, widget.services, follow: on),
        ),
      ],
    );
  }
}
