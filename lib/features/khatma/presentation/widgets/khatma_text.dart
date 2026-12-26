import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The name the user typed, or a plain one when they left it blank.
String khatmaName(BuildContext context, Khatma khatma) =>
    khatma.name ?? khatmaDefaultName(context, khatma.template);

String khatmaDefaultName(BuildContext context, KhatmaTemplate template) =>
    switch (template) {
      KhatmaTemplate.ramadan => context.l10n.khatmaNameRamadan,
      KhatmaTemplate.days => context.l10n.khatmaNameMine,
    };

/// "8 February", with the Western digits every number of these screens has.
String khatmaDate(BuildContext context, DayKey day) {
  final text = DateFormat(
    'd MMMM',
    Localizations.localeOf(context).languageCode,
  ).format(day.date);
  return text.replaceAllMapped(
    RegExp('[٠-٩]'),
    (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
  );
}

/// What went wrong with a change.
String khatmaNoticeText(BuildContext context, KhatmaNotice notice) =>
    switch (notice) {
      KhatmaNotice.saveFailed => context.l10n.khatmaSaveFailed,
      KhatmaNotice.tooMany => context.l10n.khatmaLimit,
    };

void showKhatmaNotice(BuildContext context, KhatmaNotice notice) =>
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(khatmaNoticeText(context, notice))));
