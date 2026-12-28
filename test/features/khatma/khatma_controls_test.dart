import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';

void main() {
  testWidgets('the small choices are a full finger wide and tall', (
    tester,
  ) async {
    final chosen = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KhatmaSegments<int>(
                  options: const {0: 'Ongoing', 1: 'Completed'},
                  selected: 0,
                  onSelected: (v) => chosen.add('tab $v'),
                ),
                const SizedBox(height: 40),
                KhatmaChip(label: '30 days', onTap: () => chosen.add('chip')),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // Just above the drawn pill still counts, and once.
    final chip = tester.getRect(find.byType(KhatmaChip));
    await tester.tapAt(chip.topCenter + const Offset(0, 2));
    await tester.tapAt(chip.center);
    expect(chosen, ['chip', 'chip']);
    await tester.tap(find.text('Completed'));
    expect(chosen.last, 'tab 1');
  });
}
