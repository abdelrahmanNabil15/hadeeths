import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/app_icons.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';

class _CountingHaptics implements Haptics {
  int selections = 0;

  @override
  void selection() => selections++;

  @override
  void alignment() {}
}

void main() {
  Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: direction,
          child: Scaffold(body: ListView(children: [child])),
        ),
      );

  group('SettingsSection', () {
    testWidgets('shows its heading, rows and explanation', (tester) async {
      await tester.pumpWidget(
        host(
          const SettingsSection(
            title: 'Mushaf',
            footer: 'How the pages look.',
            children: [
              SettingsRow(icon: Icons.title, title: 'One'),
              SettingsRow(icon: Icons.title, title: 'Two'),
            ],
          ),
        ),
      );
      expect(find.text('Mushaf'), findsOneWidget);
      expect(find.text('How the pages look.'), findsOneWidget);
      // One hairline between the two rows.
      expect(find.byType(Divider), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Mushaf')),
        isSemantics(isHeader: true),
      );
    });
  });

  group('SettingsRow', () {
    testWidgets('says what is chosen and opens on a tap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          SettingsRow(
            icon: Icons.translate,
            title: 'Language',
            value: 'English',
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('English'), findsOneWidget);
      expect(find.byIcon(AppIcons.chevron), findsOneWidget);
      await tester.tap(find.text('Language'));
      expect(taps, 1);
    });

    testWidgets('the arrow points onward in Arabic too', (tester) async {
      await tester.pumpWidget(
        host(
          SettingsRow(icon: Icons.translate, title: 'اللغة', onTap: () {}),
          direction: TextDirection.rtl,
        ),
      );
      // One glyph that the icon font mirrors in right-to-left text; never a left arrow chosen for
      // Arabic, which the mirroring would turn back to the right.
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.chevron));
      expect(icon.icon!.matchTextDirection, isTrue);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
      expect(
        Directionality.of(tester.element(find.byIcon(AppIcons.chevron))),
        TextDirection.rtl,
      );
    });

    testWidgets('an action has no arrow; a destructive one is red', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          SettingsRow(
            icon: Icons.delete_forever_outlined,
            title: 'Delete',
            destructive: true,
            showChevron: false,
            onTap: () {},
          ),
        ),
      );
      expect(find.byIcon(AppIcons.chevron), findsNothing);
      final context = tester.element(find.text('Delete'));
      expect(
        tester.widget<Text>(find.text('Delete')).style!.color,
        Theme.of(context).colorScheme.error,
      );
    });
  });

  group('SettingsSwitchRow', () {
    testWidgets('the whole row flips the switch, with a light tick', (
      tester,
    ) async {
      final haptics = _CountingHaptics();
      final changes = <bool>[];
      await tester.pumpWidget(
        host(
          SettingsSwitchRow(
            icon: Icons.vibration,
            title: 'Vibrate',
            subtitle: 'Shake the phone',
            value: true,
            onChanged: changes.add,
            haptics: haptics,
          ),
        ),
      );
      await tester.tap(find.text('Shake the phone'));
      expect(changes, [false]);
      expect(haptics.selections, 1);
    });

    testWidgets('a disabled row does nothing', (tester) async {
      final haptics = _CountingHaptics();
      await tester.pumpWidget(
        host(
          SettingsSwitchRow(
            title: 'Vibrate',
            value: true,
            onChanged: null,
            haptics: haptics,
          ),
        ),
      );
      await tester.tap(find.text('Vibrate'));
      expect(haptics.selections, 0);
    });
  });

  group('SettingsChoiceChips', () {
    testWidgets('marks the chosen one and reports a new choice', (
      tester,
    ) async {
      final picked = <int>[];
      await tester.pumpWidget(
        host(
          SettingsChoiceChips<int>(
            label: 'Before',
            selected: 5,
            onSelected: picked.add,
            options: const [(0, 'At the time'), (5, '5 min'), (10, '10 min')],
          ),
        ),
      );
      expect(find.text('Before'), findsOneWidget);
      final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      expect([for (final c in chips) c.selected], [false, true, false]);
      await tester.tap(find.text('10 min'));
      expect(picked, [10]);
    });
  });

  group('showChoiceSheet', () {
    Future<void> open(WidgetTester tester, ValueChanged<String?> done) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => done(
                  await showChoiceSheet<String>(
                    context,
                    title: 'Theme',
                    explanation: 'How the app looks.',
                    selected: 'light',
                    options: const [('light', 'Light'), ('dark', 'Dark')],
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('checks the current choice and returns the new one', (
      tester,
    ) async {
      String? result;
      await open(tester, (v) => result = v);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('How the app looks.'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(result, 'dark');
      expect(find.text('Theme'), findsNothing);
    });

    testWidgets('dismissing it returns nothing', (tester) async {
      String? result = 'unset';
      await open(tester, (v) => result = v);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });
  });

  testWidgets('withBottomInset adds the space under the page', (tester) async {
    late EdgeInsets padding;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 90)),
        child: Builder(
          builder: (context) {
            padding = const EdgeInsets.all(16).withBottomInset(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(padding, const EdgeInsets.fromLTRB(16, 16, 16, 106));
  });
}
