import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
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
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Text(
            context.l10n.imsakiyaTitle,
            style: const TextStyle(
              fontSize: AppTextSize.heading,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: BlocBuilder<ImsakiyaCubit, ImsakiyaState>(
          builder: (context, state) => switch (state.status) {
            ImsakiyaStatus.loading => const LoadingView(),
            ImsakiyaStatus.needsPlace => _Message(
              text: context.l10n.imsakiyaNeedsPlace,
            ),
            ImsakiyaStatus.unavailable => _Message(
              text: context.l10n.imsakiyaUnavailable,
            ),
            ImsakiyaStatus.ready => _Ready(state: state, sharer: sharer),
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: AppTextSize.body, height: 1.7),
      ),
    ),
  );
}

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
    final colors = AppColors.of(context);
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
        Positioned.fill(
          child: GeometricPattern(
            color: scheme.onSurface.withValues(alpha: 0.045),
            tileSize: 72,
          ),
        ),
        ContentWidth(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  children: [
                    Text(
                      l10n.imsakiyaHeading('${table.season.hijriYear}'),
                      style: TextStyle(
                        fontFamily: AppFonts.editorial,
                        fontSize: 36,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${imsakiyaMonths(l10n, table)} · ${l10n.imsakiyaApprox}',
                      style: TextStyle(
                        fontSize: AppTextSize.meta + 1,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place_outlined,
                              size: 20,
                              color: colors.gold,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              place,
                              style: const TextStyle(
                                fontSize: AppTextSize.body,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ImsakiyaTable(rows: table.rows, highlight: highlight),
                  ],
                ),
              ),
              if (widget.sharer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ).withBottomInset(context),
                  child: _ShareButton(busy: _busy, onTap: _share),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final label = context.l10n.imsakiyaShare;
    final radius = BorderRadius.circular(22);
    return Semantics(
      button: true,
      enabled: !busy,
      label: label,
      excludeSemantics: true,
      onTap: busy ? null : onTap,
      child: PressableScale(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(scheme.primary, Colors.white, 0.22)!,
                scheme.primary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.32),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: busy ? null : onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: AppTextSize.heading,
                            fontWeight: FontWeight.w800,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Icon(
                        Icons.share_outlined,
                        color: colors.heroAccent,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
