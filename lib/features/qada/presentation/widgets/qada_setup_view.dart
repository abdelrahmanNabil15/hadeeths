import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// First screen: how many days are owed.
class QadaSetupView extends StatefulWidget {
  const QadaSetupView({super.key});

  @override
  State<QadaSetupView> createState() => _QadaSetupViewState();
}

class _QadaSetupViewState extends State<QadaSetupView> {
  static const _presets = [3, 5, 7];
  static const _defaultTotal = 7;

  int _total = _defaultTotal;

  Future<void> _askOther() async {
    final entered = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(initial: _total),
    );
    if (entered != null && mounted) setState(() => _total = entered);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final cubit = context.read<QadaCubit>();
    final isOther = !_presets.contains(_total);
    return PremiumCanvas(
      child: ContentWidth(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                children: [
                  Center(
                    child: ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: 160,
                        child: CustomPaint(
                          painter: _CalendarMoonPainter(
                            line: colors.gold,
                            muted: scheme.onSurface.withValues(alpha: 0.12),
                            glow: colors.gold,
                            face: scheme.surface,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.qadaEmptyTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 40,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.qadaEmptyBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppTextSize.body,
                      height: 1.7,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PremiumSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.qadaHowMany,
                          style: const TextStyle(
                            fontSize: AppTextSize.heading,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            for (final n in _presets)
                              PremiumPill(
                                label: premiumNumber(digits, n),
                                selected: _total == n,
                                onTap: () => setState(() => _total = n),
                              ),
                            PremiumPill(
                              label: isOther
                                  ? premiumNumber(digits, _total)
                                  : l10n.qadaOther,
                              icon: Icons.edit_outlined,
                              selected: isOther,
                              onTap: _askOther,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.qadaNotSure,
                          style: TextStyle(
                            fontSize: AppTextSize.meta + 1,
                            height: 1.6,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // The action stays at the bottom of the screen, whatever the text size.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.sm,
              ).withBottomInset(context),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PremiumBigButton(
                    label: premiumLocalized(digits, l10n.qadaSaveDays(_total)),
                    colors: [
                      Color.lerp(scheme.primary, Colors.white, 0.22)!,
                      scheme.primary,
                    ],
                    foreground: scheme.onPrimary,
                    glow: scheme.primary,
                    onTap: () => cubit.setTotal(_total),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.secondary,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      await cubit.setTotal(0);
                      if (!cubit.state.saveFailed) navigator.maybePop();
                    },
                    child: Text(
                      l10n.qadaNothingOwed,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A calendar with a crescent, in thin gold lines, over a soft glow. Drawn, not an image.
class _CalendarMoonPainter extends CustomPainter {
  _CalendarMoonPainter({
    required this.line,
    required this.muted,
    required this.glow,
    required this.face,
  });

  final Color line;
  final Color muted;
  final Color glow;
  final Color face;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final u = size.width / 220;
    canvas.drawCircle(
      c,
      size.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.22), glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: size.width / 2)),
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c.translate(0, 8 * u),
        width: 132 * u,
        height: 112 * u,
      ),
      Radius.circular(22 * u),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5 * u
      ..strokeCap = StrokeCap.round
      ..color = line;
    canvas.drawRRect(body, Paint()..color = face);
    canvas.drawRRect(body, stroke);
    // The header line and the two rings the pages hang on.
    final top = body.top + 30 * u;
    canvas.drawLine(Offset(body.left, top), Offset(body.right, top), stroke);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * u
      ..strokeCap = StrokeCap.round
      ..color = line;
    for (final dx in [-30, 30]) {
      final x = c.dx + dx * u;
      canvas.drawLine(
        Offset(x, body.top - 14 * u),
        Offset(x, body.top + 10 * u),
        ring,
      );
    }
    // Days: four small squares in the first row, two in the second.
    final cell = Paint()..color = muted;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < (row == 0 ? 4 : 2); col++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              body.left + (16 + col * 27) * u,
              top + (14 + row * 24) * u,
              19 * u,
              15 * u,
            ),
            Radius.circular(5 * u),
          ),
          cell,
        );
      }
    }
    // The crescent, cut from a disc.
    final moon = Offset(body.right - 34 * u, body.bottom - 28 * u);
    final disc = Path()..addOval(Rect.fromCircle(center: moon, radius: 21 * u));
    final bite = Path()
      ..addOval(
        Rect.fromCircle(center: moon.translate(9 * u, -7 * u), radius: 18 * u),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, disc, bite),
      Paint()..color = line,
    );
    // A four-point sparkle by the calendar's corner.
    final s = Offset(body.right + 6 * u, body.top - 6 * u);
    final star = Path()
      ..moveTo(s.dx, s.dy - 14 * u)
      ..quadraticBezierTo(s.dx, s.dy, s.dx + 14 * u, s.dy)
      ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy + 14 * u)
      ..quadraticBezierTo(s.dx, s.dy, s.dx - 14 * u, s.dy)
      ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy - 14 * u)
      ..close();
    canvas.drawPath(star, Paint()..color = line);
  }

  @override
  bool shouldRepaint(_CalendarMoonPainter old) =>
      old.line != line ||
      old.muted != muted ||
      old.glow != glow ||
      old.face != face;
}

/// Asks for a number of days (1 to 999).
class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.initial});

  final int initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initial}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_controller.text);
    if (n != null && n >= 1 && n <= QadaSnapshot.maxTotal) {
      Navigator.of(context).pop(n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(context.l10n.qadaOtherTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(material.cancelButtonLabel),
        ),
        TextButton(onPressed: _submit, child: Text(material.okButtonLabel)),
      ],
    );
  }
}
