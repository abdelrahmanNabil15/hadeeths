import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/design_system/typography.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/features/daily_hadith/domain/daily_hadith_service.dart';
import 'package:mynewapp/features/daily_hadith/presentation/state/daily_hadith_cubit.dart';
import 'package:mynewapp/features/hadiths/presentation/pages/hadith_details_page.dart';
import 'package:mynewapp/features/prayer_times/domain/hijri_date.dart';
import 'package:mynewapp/features/prayer_times/presentation/date_labels.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The hadith of the day as a page of a tear-off wall calendar: the month in both calendars on
/// the binding, the day's number large, and the hadith under the perforation, with where it was
/// chosen from and the source. Tapping it opens the hadith with its explanation.
///
/// Hidden when there is nothing to choose from; a line with a retry when it could not be loaded.
class HadithCalendarPage extends StatelessWidget {
  const HadithCalendarPage({
    super.key,
    required this.service,
    required this.date,
    this.hijri,
  });

  final DailyHadithService service;

  /// Today, on the wall clock of the user's place.
  final DateTime date;
  final HijriDate? hijri;

  @override
  Widget build(BuildContext context) {
    final language = context.apiLanguage;
    return BlocProvider(
      key: ValueKey(language),
      create: (_) => DailyHadithCubit(service, language: language)..load(),
      child: BlocBuilder<DailyHadithCubit, DailyHadithState>(
        builder: (context, state) => switch (state.status) {
          DailyHadithStatus.none => const SizedBox.shrink(),
          DailyHadithStatus.failure => _Unavailable(
            onRetry: context.read<DailyHadithCubit>().load,
          ),
          _ => _Page(date: date, hijri: hijri, hadith: state.hadith),
        },
      ),
    );
  }
}

/// The calendar's red, the colour of the printed wall calendars it recalls.
Color _binding(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF9E3A33)
    : const Color(0xFF9B2C25);

class _Page extends StatelessWidget {
  const _Page({required this.date, required this.hijri, required this.hadith});

  final DateTime date;
  final HijriDate? hijri;

  /// `null` while it loads: the page shows its date with an empty space for the hadith.
  final DailyHadith? hadith;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = context.digits;
    final type = AppTypography.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF1E2622) : colors.readingSurface;
    final under = dark ? const Color(0xFF18201C) : const Color(0xFFEBE4D4);
    final red = _binding(context);
    const onRed = Color(0xFFF7E8D8);
    final hijriDate = hijri;
    final hadith = this.hadith;

    void open() => Navigator.of(
      context,
    ).push(appRoute<void>(builder: (_) => HadithDetailsPage(id: hadith!.id)));

    final page = DecoratedBox(
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        boxShadow: dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x293C2D14),
                  blurRadius: 1,
                  offset: Offset(0, 1),
                ),
                BoxShadow(
                  color: Color(0x473C2D14),
                  blurRadius: 14,
                  spreadRadius: -6,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The binding, with the two holes the page hangs from.
            Container(
              color: red,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs + 2,
              ),
              child: DefaultTextStyle.merge(
                style: type.meta.copyWith(
                  color: onRed,
                  fontWeight: FontWeight.w700,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${gregorianMonthName(l10n, date.month)} ${digits.format(date.year)}',
                      ),
                    ),
                    if (hijriDate != null)
                      Text(
                        '${hijriMonthName(l10n, hijriDate.month)} ${digits.format(hijriDate.year)}',
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    digits.format(date.day),
                    style: type.number.copyWith(
                      fontSize: AppTextSize.counter - 4,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      color: red,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          weekdayName(l10n, date.weekday),
                          textAlign: TextAlign.end,
                          style: type.body.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (hijriDate != null)
                          Text(
                            '${digits.format(hijriDate.day)} ${hijriMonthName(l10n, hijriDate.month)}',
                            textAlign: TextAlign.end,
                            style: type.meta,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: _Perforation(),
            ),
            if (hadith == null)
              const SizedBox(height: 120)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.dailyHadithHeading,
                      textAlign: TextAlign.center,
                      style: type.meta.copyWith(
                        color: colors.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      hadith.title,
                      textAlign: TextAlign.center,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: type.editorial.copyWith(
                        fontWeight: FontWeight.w400,
                        fontSize: AppTextSize.heading + 3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.dailyHadithFrom(hadith.categoryTitle),
                      textAlign: TextAlign.center,
                      style: type.meta,
                    ),
                    Text(
                      l10n.sourceCredit,
                      textAlign: TextAlign.center,
                      style: type.meta,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    final calendar = Stack(
      children: [
        // The pages still to come, showing under this one.
        Positioned.fill(
          child: Transform.translate(
            offset: const Offset(3, 6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: under,
                borderRadius: BorderRadius.circular(AppSpacing.xs),
              ),
            ),
          ),
        ),
        Transform.rotate(angle: -0.008, child: page),
      ],
    );

    if (hadith == null) {
      return Semantics(
        label: l10n.loading,
        excludeSemantics: true,
        child: calendar,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label:
              '${l10n.dailyHadithHeading}: ${hadith.title}. ${l10n.dailyHadithFrom(hadith.categoryTitle)}',
          excludeSemantics: true,
          onTap: open,
          child: GestureDetector(onTap: open, child: calendar),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            onPressed: open,
            child: Text(
              l10n.homeReadHadith,
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The dashed line the day's page tears along.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF343C37)
        : const Color(0xFFE2D8C3);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: CustomPaint(
        size: const Size(double.infinity, 2),
        painter: _DashPainter(color),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 1), Offset(x + 5, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.dailyHadithUnavailable,
            style: AppTypography.of(context).body,
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(l10n.retry)),
      ],
    );
  }
}
