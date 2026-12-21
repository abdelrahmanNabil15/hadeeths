import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/features/ramadan/domain/imsakiya.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/imsakiya_labels.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Fajr is the night's end: an indigo. Maghrib is the sunset: a warm amber. Lighter in dark mode.
Color imsakiyaFajrColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFF9DB0FF) : const Color(0xFF2E3F8F);
Color imsakiyaMaghribColor(Brightness b) =>
    b == Brightness.dark ? const Color(0xFFFFB066) : const Color(0xFFC2561A);

/// Every row of the shared image is exactly this tall.
const _compactRowHeight = 17.5;

/// Column widths, shared by the header and the rows so they line up.
const _flexes = [0.95, 2.05, 1.8, 1.8];

/// The month table: day, date, Fajr, Maghrib. [highlight] is the row for today, if any.
///
/// The same table is used on screen and in the shared image; [scale] shrinks the text for the
/// image's two half-size columns, and [framed] draws the card (rounded, hairline edge).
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
    final colors = AppColors.of(context);
    final body = compact ? 10.0 : AppTextSize.body;
    final rowPad = compact ? 3.0 : 9.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 14 : 22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: compact ? null : Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(compact ? 14 : 22),
        ),
        child: Column(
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
                colors: colors,
                scheme: scheme,
                l10n: l10n,
              ),
            for (var i = 0; i < padRows; i++)
              _BlankRow(stripe: (rows.length + i).isOdd),
          ],
        ),
      ),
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

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final big = compact ? 10.0 : AppTextSize.body;
    final small = compact ? 7.5 : AppTextSize.meta - 2;
    Widget cell(
      int i,
      String title, [
      String? sub,
      Color? tint,
      IconData? icon,
    ]) => Expanded(
      flex: (_flexes[i] * 10).round(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null && !compact) Icon(icon, size: 18, color: tint),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                height: compact ? 1.15 : null,
                fontSize: big,
                fontWeight: FontWeight.w800,
                color: tint ?? scheme.onSurface,
              ),
            ),
          ),
          if (sub != null)
            Text(
              sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                height: compact ? 1.1 : null,
                fontSize: small,
                fontWeight: FontWeight.w700,
                color: tint ?? colors.gold,
              ),
            ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.gold.withValues(alpha: 0.7)),
        ),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            imsakiyaFajrColor(scheme.brightness).withValues(alpha: 0.12),
            colors.goldSoft.withValues(alpha: 0.5),
            imsakiyaMaghribColor(scheme.brightness).withValues(alpha: 0.14),
          ],
          stops: const [0, 0.5, 1],
        ),
      ),
      padding: EdgeInsets.symmetric(
        vertical: compact ? 4 : AppSpacing.md,
        horizontal: compact ? 4 : AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell(0, l10n.imsakiyaColDay),
          cell(1, l10n.imsakiyaColDate),
          cell(
            2,
            l10n.imsakiyaColFajr,
            l10n.imsakiyaColFajrSub,
            imsakiyaFajrColor(scheme.brightness),
            Icons.nightlight_round,
          ),
          cell(
            3,
            l10n.imsakiyaColMaghrib,
            l10n.imsakiyaColMaghribSub,
            imsakiyaMaghribColor(scheme.brightness),
            Icons.wb_twilight,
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
    required this.colors,
    required this.scheme,
    required this.l10n,
  });

  final ImsakiyaRow row;
  final bool stripe;
  final bool today;
  final double body;
  final bool compact;
  final double pad;
  final AppColors colors;
  final ColorScheme scheme;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    TextStyle style({bool bold = false}) => TextStyle(
      fontSize: body,
      fontWeight: bold || today ? FontWeight.w800 : FontWeight.w600,
      color: scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget cell(int i, String text, {bool bold = false, Color? color}) =>
        Expanded(
          flex: (_flexes[i] * 10).round(),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: style(
                bold: bold,
              ).copyWith(color: color, height: compact ? 1.15 : null),
            ),
          ),
        );
    return Semantics(
      container: true,
      selected: today,
      child: Container(
        margin: today
            ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
            : null,
        padding: EdgeInsets.symmetric(vertical: pad, horizontal: today ? 4 : 8),
        decoration: BoxDecoration(
          color: today
              ? colors.heroAccent.withValues(alpha: 0.32)
              : stripe
              ? scheme.onSurface.withValues(alpha: 0.035)
              : null,
          borderRadius: today ? BorderRadius.circular(12) : null,
          border: today ? Border.all(color: colors.heroAccent) : null,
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
