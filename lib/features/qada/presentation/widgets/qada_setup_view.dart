import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/cloth_emblem.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/premium_surfaces.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/presentation/state/qada_cubit.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The tent over the screen before there is a plan, with a bowl of dates under its lamp.
const qadaSetupTent = RamadanTent(
  ornament: TentOrnament.leaves,
  centre: 118,
  below: 132,
  childSize: 148,
  child: ClothEmblem(ClothFigure.dates, size: 148),
);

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
    final cubit = context.read<QadaCubit>();
    final isOther = !_presets.contains(_total);
    return TentScaffold(
      title: l10n.qadaTitle,
      tent: qadaSetupTent,
      // The action stays at the bottom of the screen, whatever the text size.
      bottom: ContentWidth(
        child: Padding(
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
                onTap: () => cubit.setTotal(_total),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onSurfaceVariant,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  await cubit.setTotal(0);
                  if (!cubit.state.saveFailed) await navigator.maybePop();
                },
                child: Text(
                  l10n.qadaNothingOwed,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
      children: [
        TentPage(
          child: Column(
            children: [
              TentTitle(l10n.qadaTitle, subtitle: l10n.qadaEmptyBody),
              const ClothSeam(space: AppSpacing.xxl),
              Text(
                l10n.qadaHowMany,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.editorial,
                  fontSize: AppTextSize.display,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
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
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.qadaNotSure,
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
      ],
    );
  }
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
