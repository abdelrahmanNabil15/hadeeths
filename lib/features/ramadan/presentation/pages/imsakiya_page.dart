import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_converter.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences_repository.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_times_calculator.dart';
import 'package:mynewapp/features/ramadan/presentation/state/imsakiya_cubit.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_labels.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_share_card.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_table.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The Ramadan month table for the saved place: Fajr and Maghrib for every day, today's row
/// highlighted, and a button that shares it as a picture. Worked out on the device, offline.
class ImsakiyaPage extends StatelessWidget {
  const ImsakiyaPage({
    super.key,
    required this.preferences,
    required this.calculator,
    required this.hijri,
    this.clock = const SystemClock(),
    this.sharer,
  });

  final PrayerPreferencesRepository preferences;
  final PrayerTimesCalculator calculator;
  final HijriConverter hijri;
  final Clock clock;

  /// Null hides the share button (the share-cards switch is off).
  final ImageSharer? sharer;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImsakiyaCubit(
        preferences: preferences,
        calculator: calculator,
        clock: clock,
        hijri: hijri,
      )..load(),
      child: BlocBuilder<ImsakiyaCubit, ImsakiyaState>(
        builder: (context, state) => switch (state.status) {
          ImsakiyaStatus.loading => TentScaffold(
            title: context.l10n.imsakiyaTitle,
            tent: _tent,
            children: const [SizedBox(height: 240, child: LoadingView())],
          ),
          ImsakiyaStatus.needsPlace => _message(
            context,
            context.l10n.imsakiyaNeedsPlace,
          ),
          ImsakiyaStatus.unavailable => _message(
            context,
            context.l10n.imsakiyaUnavailable,
          ),
          ImsakiyaStatus.ready => _Ready(state: state, sharer: sharer),
        },
      ),
    );
  }

  static Widget _message(BuildContext context, String text) => TentScaffold(
    title: context.l10n.imsakiyaTitle,
    tent: _tent,
    children: [
      TentPage(child: TentTitle(context.l10n.imsakiyaTitle)),
      TentPage(
        top: AppSpacing.sm,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppTextSize.body, height: 1.7),
        ),
      ),
    ],
  );
}

/// The rosette stands on the tent's edge like the sun at the horizon: the table's two times.
const _tent = RamadanTent(ornament: TentOrnament.sun, centre: 150, below: 42);

class _Ready extends StatefulWidget {
  const _Ready({required this.state, required this.sharer});

  final ImsakiyaState state;
  final ImageSharer? sharer;

  @override
  State<_Ready> createState() => _ReadyState();
}

class _ReadyState extends State<_Ready> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    final sharer = widget.sharer;
    if (sharer == null || _busy) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final Uint8List png = data!.buffer.asUint8List();
      await sharer.sharePngs([png], text: l10n.imsakiyaTitle);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.imsakiyaShareFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final cloth = ClothColors.of(context);
    final table = widget.state.imsakiya!;
    final today = widget.state.today;
    final highlight = today == null ? null : table.rowFor(today);
    final place = widget.state.placeName ?? l10n.imsakiyaCurrentLocation;
    return Stack(
      children: [
        // The picture that gets shared, drawn far off screen so it is never seen but can be read.
        if (widget.sharer != null)
          Positioned(
            left: -10000,
            top: 0,
            child: RepaintBoundary(
              key: _boundary,
              child: Directionality(
                textDirection: Directionality.of(context),
                child: ImsakiyaShareCard(
                  table: table,
                  placeName: widget.state.placeName,
                ),
              ),
            ),
          ),
        TentScaffold(
          title: l10n.imsakiyaTitle,
          tent: _tent,
          bottom: widget.sharer == null
              ? null
              : ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.sm,
                    ).withBottomInset(context),
                    child: PremiumBigButton(
                      label: l10n.imsakiyaShare,
                      icon: Icons.share_outlined,
                      onTap: _busy ? null : _share,
                    ),
                  ),
                ),
          children: [
            LanternTitle(l10n.imsakiyaTitle),
            TentPage(
              child: Column(
                children: [
                  Text(
                    l10n.imsakiyaHeading('${table.season.hijriYear}'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.heading,
                      height: 1.6,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(
                        Icons.place_outlined,
                        size: AppSizes.iconSmall,
                        color: cloth.thread,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          place,
                          style: const TextStyle(
                            fontSize: AppTextSize.body,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${imsakiyaMonths(l10n, table)} · ${l10n.imsakiyaApprox}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.meta,
                      height: 1.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ContentWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: ImsakiyaTable(rows: table.rows, highlight: highlight),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
