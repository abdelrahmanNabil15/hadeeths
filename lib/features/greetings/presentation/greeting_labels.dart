import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_card.dart';
import 'package:mynewapp/l10n/l10n.dart';

String greetingTitle(AppLocalizations l10n, GreetingWords words) =>
    switch (words) {
      GreetingWords.ramadanKareem => l10n.greetingRamadanKareem,
      GreetingWords.ramadanMubarak => l10n.greetingRamadanMubarak,
      GreetingWords.everyYear => l10n.greetingEveryYear,
      GreetingWords.eidMubarak => l10n.greetingEidMubarak,
      GreetingWords.eidSaid => l10n.greetingEidSaid,
    };

String greetingDesignName(AppLocalizations l10n, GreetingDesign design) =>
    switch (design) {
      GreetingDesign.lanterns => l10n.greetingDesignLanterns,
      GreetingDesign.arches => l10n.greetingDesignArches,
      GreetingDesign.tent => l10n.greetingDesignTent,
      GreetingDesign.crescent => l10n.greetingDesignCrescent,
      GreetingDesign.glass => l10n.greetingDesignGlass,
      GreetingDesign.sunset => l10n.greetingDesignSunset,
      GreetingDesign.ivory => l10n.greetingDesignIvory,
      GreetingDesign.light => l10n.greetingDesignLight,
    };

/// What the card says, in the app's language. Names are as typed; blank ones leave their line
/// out.
GreetingText greetingText(
  BuildContext context,
  GreetingWords words, {
  String to = '',
  String from = '',
}) {
  final l10n = context.l10n;
  final receiver = to.trim(), sender = from.trim();
  return GreetingText(
    title: greetingTitle(l10n, words),
    line: switch (words) {
      GreetingWords.everyYear => l10n.greetingRamadanMubarak,
      _ when words.forEid => l10n.greetingLineEid,
      _ => l10n.greetingLineRamadan,
    },
    to: receiver.isEmpty ? null : l10n.greetingTo(receiver),
    from: sender.isEmpty ? null : l10n.greetingFrom(sender),
    direction: Directionality.of(context),
    appName: l10n.appName,
  );
}
