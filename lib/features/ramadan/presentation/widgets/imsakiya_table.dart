import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_labels.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Fajr is the night's end: indigo. Maghrib is the sunset: madder. Lighter in dark mode.
Color imsakiyaFajrColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFFA9C3E2) : ClothColors.light.indigo;
Color imsakiyaMaghribColor(Brightness b) =>
    b == Brightness.dark ? ClothColors.dark.thread : ClothColors.light.thread;

/// Every row of the shared image is exactly this tall.
const _compactRowHeight = 17.5;

/// Column widths, shared by the header and the rows so they line up.
const _flexes = [1.15, 1.95, 1.75, 1.75];

/// The month table: day, date, Fajr, Maghrib. [highlight] is the row for today, if any.
///
/// The same table is used on screen and in the shared image; [compact] shrinks it for the image's
/// two half-size columns.
class ImsakiyaTable extends StatelessWidget {
  const ImsakiyaTable({
    super.key,
    required this.rows,
    this.highlight,
    this.compact = false,
    this.padRows = 0,
  });

  final List<ImsakiyaRow> rows;
  final ImsakiyaRow? highlight;

  /// Smaller type and tighter rows, for the shared image.
  final bool compact;

  /// Empty rows added at the end so two tables side by side end at the same height.
  final int padRows;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final body = compact ? 10.0 : AppTextSize.body;
    final rowPad = compact ? 3.0 : 9.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderRow(compact: compact),
        for (var i = 0; i < rows.length; i++)
          _Row(
            row: rows[i],
            stripe: i.isOdd,
            today: rows[i] == highlight,
            body: body,
            compact: compact,
            pad: rowPad,
            scheme: scheme,
            l10n: l10n,
          ),
        for (var i = 0; i < padRows; i++)
          _BlankRow(stripe: (rows.length + i).isOdd),
      ],
    );
  }
}

/// An empty row that keeps the stripe going, so a shorter table matches its neighbour.
class _BlankRow extends StatelessWidget {
  const _BlankRow({required this.stripe});

  final bool stripe;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: _compactRowHeight,
      color: stripe ? scheme.onSurface.withValues(alpha: 0.035) : null,
    );
  }
}

/// The columns' names on a strip of cloth: Fajr on the night's indigo, Maghrib on madder.
class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cloth = ClothColors.of(context);
    final big = compact ? 10.0 : AppTextSize.body;
    final small = compact ? 7.5 : AppTextSize.meta - 2;
    Widget cell(int i, String title, Color face, [String? sub]) => Expanded(
      flex: (_flexes[i] * 10).round(),
      child: ColoredBox(
        color: face,
        child: CustomPaint(
          painter: compact
              ? null
              : SewnEdgePainter(
                  color: cloth.cream.withValues(alpha: 0.45),
                  inset: 3.5,
                  radius: 2,
                ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: compact ? 3 : AppSpacing.md,
              horizontal: compact ? 1.5 : 5,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: TextStyle(
                      height: compact ? 1.15 : 1.35,
                      fontSize: big,
                      fontWeight: FontWeight.w800,
                      color: cloth.cream,
                    ),
                  ),
                ),
                if (sub != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      sub,
                      style: TextStyle(
                        height: compact ? 1.1 : 1.35,
                        fontSize: small,
                        fontWeight: FontWeight.w600,
                        color: cloth.cream,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cell(0, l10n.imsakiyaColDay, cloth.ground),
          cell(1, l10n.imsakiyaColDate, cloth.ground),
          cell(2, l10n.imsakiyaColFajr, cloth.indigo, l10n.imsakiyaColFajrSub),
          cell(
            3,
            l10n.imsakiyaColMaghrib,
            cloth.madder,
            l10n.imsakiyaColMaghribSub,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.row,
    required this.stripe,
    required this.today,
    required this.body,
    required this.compact,
    required this.pad,
    required this.scheme,
    required this.l10n,
  });

  final ImsakiyaRow row;
  final bool stripe;
  final bool today;
  final double body;
  final bool compact;
  final double pad;
  final ColorScheme scheme;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final cloth = ClothColors.of(context);
    TextStyle style({bool bold = false}) => TextStyle(
      fontSize: body,
      fontWeight: bold || today ? FontWeight.w800 : FontWeight.w600,
      color: today ? cloth.onOchre : scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget cell(int i, String text, {bool bold = false, Color? color}) =>
        Expanded(
          flex: (_flexes[i] * 10).round(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 1.5 : 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: style(bold: bold).copyWith(
                  color: today ? cloth.onOchre : color,
                  height: compact ? 1.15 : null,
                ),
              ),
            ),
          ),
        );
    return Semantics(
      container: true,
      selected: today,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: pad),
        decoration: BoxDecoration(
          // Today is a patch of ochre cloth on the page.
          color: today
              ? cloth.ochre
              : stripe
              ? scheme.onSurface.withValues(alpha: 0.04)
              : null,
          boxShadow: [
            if (today)
              const BoxShadow(color: Color(0x40000000), offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            cell(0, '${row.ramadanDay}', bold: true, color: scheme.primary),
            cell(1, imsakiyaDate(l10n, row)),
            cell(
              2,
              imsakiyaTime(l10n, row.fajr),
              bold: true,
              color: imsakiyaFajrColor(scheme.brightness),
            ),
            cell(
              3,
              imsakiyaTime(l10n, row.maghrib),
              bold: true,
              color: imsakiyaMaghribColor(scheme.brightness),
            ),
          ],
        ),
      ),
    );
  }
}
