import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/animated_state_switcher.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/expandable_section.dart';
import 'package:mynewapp/core/widgets/state_views.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/prayer_times/domain/geo_point.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/domain/qibla.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/prayer_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/state/qibla_compass_cubit.dart';
import 'package:mynewapp/features/prayer_times/presentation/widgets/qibla_dial.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The direction of the Kaaba from the chosen place: a number of degrees from true north and the
/// nearest compass word, with a map-style dial (north at the top). That part needs no sensor and
/// never shows a noisy reading. Below it the user can switch on the live compass, which turns the
/// dial to follow the phone.
class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key, this.haptics = const SystemHaptics()});

  /// The short vibration when the compass lines up with the Qibla.
  final Haptics haptics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.qiblaHeading)),
      body: ContentWidth(
        child: BlocBuilder<PrayerCubit, PrayerState>(
          buildWhen: (a, b) => a.preferences.location != b.preferences.location,
          builder: (context, state) {
            final place = state.preferences.location;
            if (place == null) {
              return EmptyView(
                message: l10n.qiblaNeedsPlace,
                icon: Icons.explore_outlined,
              );
            }
            final bearing = Qibla.bearing(place.point);
            if (bearing == null) {
              return EmptyView(
                message: l10n.qiblaHere,
                icon: Icons.mosque_outlined,
              );
            }
            return _QiblaBody(
              key: ValueKey(place.point),
              services: context.read<PrayerServices>(),
              haptics: haptics,
              place: place.point,
              bearing: bearing,
            );
          },
        ),
      ),
    );
  }

  /// The nearest of the eight compass words for a bearing in degrees.
  static String compassWord(AppLocalizations l10n, double bearing) {
    final index = ((bearing + 22.5) ~/ 45) % 8;
    return switch (index) {
      0 => l10n.compassN,
      1 => l10n.compassNE,
      2 => l10n.compassE,
      3 => l10n.compassSE,
      4 => l10n.compassS,
      5 => l10n.compassSW,
      6 => l10n.compassW,
      _ => l10n.compassNW,
    };
  }
}

class _QiblaBody extends StatefulWidget {
  const _QiblaBody({
    super.key,
    required this.services,
    required this.haptics,
    required this.place,
    required this.bearing,
  });

  final PrayerServices services;
  final Haptics haptics;
  final GeoPoint place;
  final double bearing;

  @override
  State<_QiblaBody> createState() => _QiblaBodyState();
}

class _QiblaBodyState extends State<_QiblaBody> with WidgetsBindingObserver {
  late final QiblaCompassCubit _compass = QiblaCompassCubit(
    services: widget.services,
    place: widget.place,
    qiblaBearing: widget.bearing,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _compass.close();
    super.dispose();
  }

  /// The sensors stop when the app is not in front: no battery use, nothing listening unseen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _compass.stop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final bearing = widget.bearing;
    final kilometres = (Qibla.distanceMetres(widget.place) / 1000).round();
    final degrees = digits.localize(bearing.round().toString());
    final direction = QiblaPage.compassWord(l10n, bearing);
    final description = '${l10n.qiblaBearing(degrees)}, $direction';
    return BlocProvider.value(
      value: _compass,
      child: BlocListener<QiblaCompassCubit, QiblaCompassState>(
        listenWhen: (a, b) => !a.aligned && b.aligned,
        listener: (context, state) => widget.haptics.alignment(),
        // Each part below rebuilds only when its own words change. The readings come many times a
        // second, and only the dial follows every one of them.
        //
        // The dial and the words under it stay in the same place whatever the compass does, and
        // the button stays at the thumb. What explains rather than guides waits in the details.
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  _Dial(bearing: bearing, description: description),
                  const SizedBox(height: AppSpacing.lg),
                  _LiveText(
                    text: (live) => _isLive(live)
                        ? (_instruction(l10n, digits, live), _turnOf(live))
                        : null,
                    builder: (context, shown) => shown == null
                        ? _StaticTexts(
                            degrees: degrees,
                            direction: direction,
                            kilometres: digits.format(kilometres),
                          )
                        : _Headline(text: shown.$1, turn: shown.$2),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _LiveText(
                    text: (live) =>
                        (live.status, live.calibrating, live.interference),
                    builder: (context, shown) => _Guidance(
                      status: shown.$1,
                      calibrating: shown.$2,
                      interference: shown.$3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ExpandableSection(
                    title: l10n.qiblaDetails,
                    child: _LiveText(
                      text: (live) => _isLive(live)
                          ? _correction(l10n, digits, live)
                          : null,
                      builder: (context, correction) => _Notes([
                        l10n.qiblaBearing(degrees),
                        ?correction,
                        l10n.qiblaNote,
                        l10n.compassHoldFlat,
                        l10n.compassCalibrate,
                      ]),
                    ),
                  ),
                ],
              ),
            ),
            _LiveText(
              text: (live) => live.status,
              builder: (context, status) =>
                  _CompassSwitch(compass: _compass, status: status),
            ),
          ],
        ),
      ),
    );
  }

  static _Turn _turnOf(QiblaCompassState live) => live.interference
      ? _Turn.unknown
      : live.aligned
      ? _Turn.none
      : live.turn! > 0
      ? _Turn.right
      : _Turn.left;

  static bool _isLive(QiblaCompassState live) =>
      live.status == CompassStatus.active;

  static String? _correction(
    AppLocalizations l10n,
    Digits digits,
    QiblaCompassState live,
  ) => live.declination == null
      ? null
      : l10n.compassCorrection(_signed(digits, live.declination!));

  static String _signed(Digits digits, double value) {
    final text = '${value >= 0 ? '+' : '-'}${value.abs().toStringAsFixed(1)}';
    final localized = digits.localize(text);
    return digits.arabicIndic ? localized.replaceAll('.', '٫') : localized;
  }

  /// "Turn right 40°", "Turn left 12°" or "You are facing the Qibla". The number is rounded to
  /// 5 degrees so a screen reader is not interrupted by every small change.
  static String _instruction(
    AppLocalizations l10n,
    Digits digits,
    QiblaCompassState live,
  ) {
    if (live.interference) return l10n.compassUnreliable;
    if (live.aligned) return l10n.compassAligned;
    final turn = live.turn!;
    final rounded = math.max(5, (turn.abs() / 5).round() * 5);
    final text = digits.format(rounded);
    return turn > 0 ? l10n.compassTurnRight(text) : l10n.compassTurnLeft(text);
  }
}

/// Which way to turn, for the sign beside the instruction.
enum _Turn { right, left, none, unknown }

/// Rebuilds [builder] only when what [text] picks from the compass changes.
class _LiveText<T> extends StatelessWidget {
  const _LiveText({required this.text, required this.builder});

  final T Function(QiblaCompassState live) text;
  final Widget Function(BuildContext context, T shown) builder;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<QiblaCompassCubit, QiblaCompassState, T>(
        selector: text,
        builder: builder,
      );
}

/// The compass, as wide as the page allows, with what it shows in words for a screen reader.
class _Dial extends StatelessWidget {
  const _Dial({required this.bearing, required this.description});

  final double bearing;

  /// Read aloud while the compass is off.
  final String description;

  static const _largest = 320.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final labels = [l10n.compassN, l10n.compassE, l10n.compassS, l10n.compassW];
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: _LiveText(
          text: (live) => _QiblaBodyState._isLive(live)
              ? _QiblaBodyState._instruction(l10n, digits, live)
              : null,
          builder: (context, instruction) => Semantics(
            container: true,
            liveRegion: instruction != null,
            label: instruction ?? description,
            excludeSemantics: true,
            child: BlocBuilder<QiblaCompassCubit, QiblaCompassState>(
              builder: (context, live) {
                final isLive = _QiblaBodyState._isLive(live);
                return QiblaDial(
                  size: math.min(_largest, constraints.maxWidth),
                  north: isLive ? -live.trueHeading! : 0,
                  marker: !isLive
                      ? bearing
                      : live.interference
                      ? null
                      : live.turn,
                  live: isLive,
                  aligned: live.aligned,
                  labels: labels,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// While the compass is off: the compass word with the bearing, and how far the Kaaba is.
class _StaticTexts extends StatelessWidget {
  const _StaticTexts({
    required this.degrees,
    required this.direction,
    required this.kilometres,
  });

  final String degrees;
  final String direction;
  final String kilometres;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: [
          Text(direction, textAlign: TextAlign.center, style: _title(context)),
          Text(
            '$degrees°',
            style: AppTypography.of(context).number.copyWith(
              fontSize: AppTextSize.display,
              color: ClothColors.of(context).thread,
            ),
          ),
        ],
      ),
      _Hint(context.l10n.qiblaDistance(kilometres)),
    ],
  );
}

TextStyle _title(BuildContext context) => TextStyle(
  fontFamily: AppFonts.editorial,
  fontSize: 32,
  height: 1.35,
  fontWeight: FontWeight.w700,
  color: Theme.of(context).colorScheme.onSurface,
);

/// A quiet centred line.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: AppTextSize.meta,
      height: AppLineHeight.body,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

/// While the compass is live: what to do next, or that the phone faces the Qibla. Alignment is
/// shown by the words and the check mark, not by colour alone.
class _Headline extends StatelessWidget {
  const _Headline({required this.text, required this.turn});

  final String text;
  final _Turn turn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final aligned = turn == _Turn.none;
    final sign = switch (turn) {
      // These two are never mirrored: right is right in every language.
      _Turn.right => Icons.turn_right,
      _Turn.left => Icons.turn_left,
      _Turn.none => Icons.check_circle,
      _Turn.unknown => null,
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (sign != null) ...[
          AppIcon(
            sign,
            size: 34,
            color: aligned ? scheme.primary : ClothColors.of(context).thread,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: _title(
              context,
            ).copyWith(color: aligned ? scheme.primary : null),
          ),
        ),
      ],
    );
  }
}

/// The one thing worth saying in the present state: what the compass reads, how to hold the
/// phone, that something disturbs it, or why it cannot be used.
class _Guidance extends StatelessWidget {
  const _Guidance({
    required this.status,
    required this.calibrating,
    required this.interference,
  });

  final CompassStatus status;
  final bool calibrating;
  final bool interference;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (message, isProblem) = switch (status) {
      CompassStatus.off => (l10n.compassPrivacy, false),
      CompassStatus.starting => (
        calibrating ? l10n.compassCalibrate : l10n.compassStarting,
        false,
      ),
      CompassStatus.active =>
        interference
            ? (l10n.compassInterference, true)
            : (l10n.compassHoldFlat, false),
      CompassStatus.unavailable => (l10n.compassUnavailable, true),
      CompassStatus.modelExpired => (l10n.compassModelExpired, true),
    };
    return AnimatedStateSwitcher(
      child: isProblem
          ? StatusBanner(
              key: ValueKey(message),
              message: message,
              kind: StatusKind.error,
            )
          : SizedBox(
              key: ValueKey(message),
              width: double.infinity,
              child: Semantics(
                liveRegion: status == CompassStatus.starting,
                child: _Hint(message),
              ),
            ),
    );
  }
}

/// The paragraphs inside the details.
class _Notes extends StatelessWidget {
  const _Notes(this.paragraphs);

  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      for (final text in paragraphs)
        Text(
          text,
          style: TextStyle(
            fontSize: AppTextSize.meta,
            height: AppLineHeight.body,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
    ],
  );
}

/// Starts and stops the live compass. Always at the foot of the screen, at the thumb.
class _CompassSwitch extends StatelessWidget {
  const _CompassSwitch({required this.compass, required this.status});

  final QiblaCompassCubit compass;
  final CompassStatus status;

  @override
  Widget build(BuildContext context) {
    // Out-of-date correction data: the compass is not offered.
    if (status == CompassStatus.modelExpired) return const SizedBox.shrink();
    final l10n = context.l10n;
    final running =
        status == CompassStatus.active || status == CompassStatus.starting;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        child: SizedBox(
          width: double.infinity,
          child: running
              ? OutlinedButton.icon(
                  onPressed: compass.stop,
                  icon: const AppIcon(Icons.explore_off_outlined),
                  label: Text(l10n.compassStop),
                )
              : FilledButton.icon(
                  onPressed: compass.start,
                  icon: const AppIcon(Icons.explore_outlined),
                  label: Text(l10n.compassUse),
                ),
        ),
      ),
    );
  }
}
