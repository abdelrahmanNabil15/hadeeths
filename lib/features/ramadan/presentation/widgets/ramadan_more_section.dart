import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/ramadan/presentation/state/ramadan_hub_cubit.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/reload_on_show.dart';
import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:mynewapp/features/tips/presentation/tip_host.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Ramadan's rows under More: the preparation until Ramadan starts, the imsakiya during it, and
/// the qada counter and the greeting cards all year.
class RamadanMoreSection extends StatefulWidget {
  const RamadanMoreSection({
    super.key,
    required this.clock,
    required this.facts,
    required this.hubPage,
    this.imsakiyaPage,
    this.qadaPage,
    this.greetingPage,
  });

  final Clock clock;
  final RamadanFacts facts;
  final WidgetBuilder hubPage;

  /// The other screens; one that is null is not listed.
  final WidgetBuilder? imsakiyaPage;
  final WidgetBuilder? qadaPage;
  final WidgetBuilder? greetingPage;

  @override
  State<RamadanMoreSection> createState() => _RamadanMoreSectionState();
}

class _RamadanMoreSectionState extends State<RamadanMoreSection>
    with WidgetsBindingObserver, ReloadOnShow {
  late final RamadanHubCubit _cubit = RamadanHubCubit(
    clock: widget.clock,
    facts: widget.facts,
  );

  @override
  void reload() => _cubit.load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _open(WidgetBuilder page) =>
      Navigator.of(context).push(appRoute<void>(builder: page));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<RamadanHubCubit, RamadanHubSnapshot?>(
      bloc: _cubit,
      builder: (context, now) {
        final rows = [
          if (now?.preparing ?? false)
            SettingsRow(
              icon: Icons.nightlight_outlined,
              title: l10n.ramadanPrepTitle,
              onTap: () => _open(widget.hubPage),
            ),
          if ((now?.inRamadan ?? false) && widget.imsakiyaPage != null)
            SettingsRow(
              icon: Icons.schedule_rounded,
              title: l10n.imsakiyaTitle,
              onTap: () => _open(widget.imsakiyaPage!),
            ),
          if (widget.qadaPage != null)
            TipTarget(
              tip: Tip.qada,
              child: SettingsRow(
                icon: Icons.check_circle_outline,
                title: l10n.qadaTitle,
                onTap: () => _open(widget.qadaPage!),
              ),
            ),
          if (widget.greetingPage != null)
            TipTarget(
              tip: Tip.greetings,
              child: SettingsRow(
                icon: Icons.image_outlined,
                tint: SettingsTint.gold,
                title: l10n.greetingTitle,
                onTap: () => openCardStudio(context, widget.greetingPage!),
              ),
            ),
        ];
        return rows.isEmpty
            ? const SizedBox.shrink()
            : SettingsSection(title: l10n.moreRamadanHeading, children: rows);
      },
    );
  }
}
