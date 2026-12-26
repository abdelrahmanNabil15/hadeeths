import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/widgets/ayah_marker.dart';
import 'package:mynewapp/features/quran/presentation/widgets/verse_flow.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    double scale = 1,
    void Function(Verse)? onVerse,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: SingleChildScrollView(
            // Left to right, as in the English interface: the text sets its own direction.
            child: VerseFlow(
              verses: [
                for (var i = 1; i <= 11; i++)
                  Verse(sura: 93, number: i, text: 'قلى ' * (i % 3 + 1)),
              ],
              style: const TextStyle(fontSize: 24),
              bookmarks: const [VerseRef(93, 2)],
              onVerseActions: onVerse ?? (_) {},
              markerStyle: AyahMarkerStyle.rosette,
            ),
          ),
        ),
      ),
    ),
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('verse numbers follow the text, at $scale', (tester) async {
      await show(tester, scale: scale);
      final markers = [
        for (final marker in tester.widgetList<AyahMarker>(
          find.byType(AyahMarker),
        ))
          (marker.number, tester.getRect(find.byWidget(marker))),
      ];
      expect(markers.map((m) => m.$1), [for (var i = 1; i <= 11; i++) i]);
      var together = 0;
      for (var i = 1; i < markers.length; i++) {
        final (before, after) = (markers[i - 1].$2, markers[i].$2);
        if (after.top == before.top) {
          together++;
          expect(after.right, lessThan(before.left));
        } else {
          expect(after.top, greaterThan(before.top));
        }
      }
      expect(together, greaterThan(0));
    });
  }

  testWidgets('a number opens its own verse', (tester) async {
    final opened = <int>[];
    await show(tester, onVerse: (verse) => opened.add(verse.number));
    for (final marker in tester.widgetList(find.byType(AyahMarker)).take(4)) {
      await tester.longPress(find.byWidget(marker));
    }
    expect(opened, [1, 2, 3, 4]);
  });
}
