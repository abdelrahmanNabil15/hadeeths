import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/shell/glass_navigation_bar.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';

const _destinations = [
  GlassDestination(
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
    label: 'Hadiths',
  ),
  GlassDestination(
    icon: Icons.mosque_outlined,
    selectedIcon: Icons.mosque,
    label: 'Prayer',
  ),
  GlassDestination(
    icon: Icons.grid_view_outlined,
    selectedIcon: Icons.grid_view_rounded,
    label: 'More',
  ),
];

void main() {
  Future<List<int>> pump(
    WidgetTester tester, {
    int selected = 0,
    MediaQueryData media = const MediaQueryData(size: Size(400, 800)),
    TextDirection direction = TextDirection.ltr,
  }) async {
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(data: media, child: child!),
        home: Directionality(
          textDirection: direction,
          child: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: GlassNavigationBar(
              destinations: _destinations,
              selectedIndex: selected,
              onDestinationSelected: taps.add,
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  Rect highlight(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(AnimatedAlign),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );

  testWidgets('every label shows, and a tap reports the section', (
    tester,
  ) async {
    final taps = await pump(tester);
    for (final d in _destinations) {
      expect(find.text(d.label), findsOneWidget);
    }
    expect(find.byIcon(Icons.menu_book), findsOneWidget);
    expect(find.byIcon(Icons.mosque_outlined), findsOneWidget);
    await tester.tap(find.text('Prayer'));
    expect(taps, [1]);
  });

  testWidgets('the highlight sits under the selected section', (tester) async {
    await pump(tester, selected: 2);
    await tester.pumpAndSettle();
    final more = tester.getCenter(find.text('More'));
    expect(highlight(tester).contains(more), isTrue);
    expect(
      highlight(tester).contains(tester.getCenter(find.text('Hadiths'))),
      isFalse,
    );
  });

  testWidgets('in Arabic the first section is on the right', (tester) async {
    await pump(tester, direction: TextDirection.rtl);
    await tester.pumpAndSettle();
    final first = tester.getCenter(find.text('Hadiths'));
    expect(first.dx, greaterThan(200));
    expect(highlight(tester).contains(first), isTrue);
  });

  testWidgets('the highlight slides, unless animations are off', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    final start = highlight(tester);
    await pump(tester, selected: 2);
    await tester.pump(const Duration(milliseconds: 50));
    final moving = highlight(tester);
    expect(moving.center.dx, isNot(start.center.dx));
    await tester.pumpAndSettle();
    expect(
      highlight(tester).contains(tester.getCenter(find.text('More'))),
      isTrue,
    );

    await pump(
      tester,
      media: const MediaQueryData(
        size: Size(400, 800),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(
      highlight(tester).contains(tester.getCenter(find.text('Hadiths'))),
      isTrue,
    );
  });

  testWidgets('frosted by default, solid with increased contrast', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byType(BackdropFilter), findsOneWidget);
    await pump(
      tester,
      media: const MediaQueryData(size: Size(400, 800), highContrast: true),
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('sits above the system inset and gives the page its height', (
    tester,
  ) async {
    late EdgeInsets bodyPadding;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(bottom: 34),
          ),
          child: child!,
        ),
        home: Scaffold(
          extendBody: true,
          body: Builder(
            builder: (context) {
              bodyPadding = MediaQuery.paddingOf(context);
              return const SizedBox.expand();
            },
          ),
          bottomNavigationBar: GlassNavigationBar(
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    );
    final screen = tester.getSize(find.byType(Scaffold)).height;
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.bottom, lessThanOrEqualTo(screen - 34));
    expect(bar.height, GlassNavigationBar.height);
    // The page learns how much of it the bar covers.
    expect(bodyPadding.bottom, greaterThanOrEqualTo(screen - bar.top));
  });

  testWidgets('screen readers hear each section as a selectable tab', (
    tester,
  ) async {
    await pump(tester, selected: 1);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Prayer')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('More')),
      isSemantics(isSelected: false),
    );
  });
}
