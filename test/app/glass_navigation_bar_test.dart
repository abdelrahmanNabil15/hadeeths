import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/app/shell/glass_navigation_bar.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';

const _destinations = [
  GlassDestination(glyph: ArtGlyph.hadith, label: 'Hadiths'),
  GlassDestination(glyph: ArtGlyph.prayer, label: 'Prayer'),
  GlassDestination(glyph: ArtGlyph.more, label: 'More'),
];

class _CountingHaptics implements Haptics {
  int selections = 0;

  @override
  void selection() => selections++;

  @override
  void alignment() {}
}

/// Holds the selection like the shell does, so a tap or a slide moves the bar.
class _Host extends StatefulWidget {
  const _Host({required this.haptics, this.initial = 0});

  final Haptics haptics;
  final int initial;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late int selected = widget.initial;
  final picks = <int>[];

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: const SizedBox.expand(),
    bottomNavigationBar: GlassNavigationBar(
      destinations: _destinations,
      selectedIndex: selected,
      haptics: widget.haptics,
      onDestinationSelected: (i) => setState(() {
        picks.add(i);
        selected = i;
      }),
    ),
  );
}

void main() {
  late _CountingHaptics haptics;
  setUp(() => haptics = _CountingHaptics());

  Future<_HostState> pump(
    WidgetTester tester, {
    int selected = 0,
    MediaQueryData media = const MediaQueryData(size: Size(400, 800)),
    TextDirection direction = TextDirection.ltr,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(data: media, child: child!),
        home: Directionality(
          textDirection: direction,
          child: _Host(haptics: haptics, initial: selected),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.state<_HostState>(find.byType(_Host));
  }

  Rect highlight(WidgetTester tester) =>
      tester.getRect(find.byKey(GlassNavigationBar.highlightKey));

  // Lifted, the highlight stands clearly taller than it does at rest.
  bool lifted(WidgetTester tester) =>
      highlight(tester).height >
      GlassNavigationBar.height - 2 * GlassNavigationBar.inset + 4;

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Offset centerOf(WidgetTester tester, String label) =>
      tester.getCenter(find.text(label));

  testWidgets('every label shows, and a tap selects the section', (
    tester,
  ) async {
    final host = await pump(tester);
    for (final d in _destinations) {
      expect(find.text(d.label), findsOneWidget);
    }
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is ArtIcon &&
            w.glyph == ArtGlyph.hadith &&
            w.mono == AppTheme.light().colorScheme.primary,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Prayer'));
    await tester.pumpAndSettle();
    expect(host.picks, [1]);
    expect(highlight(tester).contains(centerOf(tester, 'Prayer')), isTrue);
  });

  testWidgets('the selection lifts into glass while it travels, then lands', (
    tester,
  ) async {
    await pump(tester);
    expect(lifted(tester), isFalse);
    final start = highlight(tester).center.dx;
    await tester.tap(find.text('More'));
    await frames(tester, 7);
    // On its way: lifted, and the resting highlight has moved part of the way.
    expect(lifted(tester), isTrue);
    final moving = highlight(tester).center.dx;
    expect(moving, greaterThan(start));
    expect(moving, lessThan(centerOf(tester, 'More').dx));
    await tester.pumpAndSettle();
    expect(lifted(tester), isFalse);
    expect(highlight(tester).contains(centerOf(tester, 'More')), isTrue);
  });

  testWidgets('the glass sets down as soon as it reaches the section', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('More'));
    // It used to stay lifted until the spring was fully at rest (over half a second), which
    // read as the bar lagging behind the tap.
    await frames(tester, 28);
    expect(lifted(tester), isFalse);
    await tester.pumpAndSettle();
    expect(highlight(tester).contains(centerOf(tester, 'More')), isTrue);
  });

  testWidgets('icons and labels are drawn above the glass, never behind it', (
    tester,
  ) async {
    await pump(tester);
    final stack = tester.widget<Stack>(
      find
          .ancestor(
            of: find.byKey(GlassNavigationBar.highlightKey),
            matching: find.byType(Stack),
          )
          .at(1),
    );
    bool holds(Widget child, Finder finder) => find
        .descendant(of: find.byWidget(child), matching: finder)
        .evaluate()
        .isNotEmpty;
    final pillLayer = stack.children.indexWhere(
      (child) => holds(child, find.byKey(GlassNavigationBar.highlightKey)),
    );
    final buttonsLayer = stack.children.indexWhere(
      (child) => holds(child, find.byType(NavigationBar)),
    );
    expect(pillLayer, isNonNegative);
    expect(buttonsLayer, greaterThan(pillLayer));
  });

  testWidgets('a finger lifts the glass at once and chooses on letting go', (
    tester,
  ) async {
    final host = await pump(tester);
    final gesture = await tester.startGesture(centerOf(tester, 'More'));
    await frames(tester, 8);
    expect(lifted(tester), isTrue);
    await tester.pump(const Duration(seconds: 1));
    // It waits under the finger, still lifted, with nothing chosen yet.
    expect(highlight(tester).contains(centerOf(tester, 'More')), isTrue);
    expect(lifted(tester), isTrue);
    expect(host.picks, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(host.picks, [2]);
    expect(lifted(tester), isFalse);
  });

  testWidgets('a touch the system takes away sends the highlight back', (
    tester,
  ) async {
    final host = await pump(tester);
    final gesture = await tester.startGesture(centerOf(tester, 'More'));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(host.picks, isEmpty);
    expect(highlight(tester).contains(centerOf(tester, 'Hadiths')), isTrue);
    expect(lifted(tester), isFalse);
  });

  testWidgets('with animations off it moves at once and never lifts', (
    tester,
  ) async {
    await pump(
      tester,
      media: const MediaQueryData(
        size: Size(400, 800),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('More'));
    await tester.pump();
    expect(lifted(tester), isFalse);
    expect(highlight(tester).contains(centerOf(tester, 'More')), isTrue);
  });

  testWidgets('sliding a finger along the bar picks the section it ends on', (
    tester,
  ) async {
    final host = await pump(tester);
    final gesture = await tester.startGesture(centerOf(tester, 'Hadiths'));
    await gesture.moveBy(const Offset(40, 0));
    await frames(tester, 8);
    expect(lifted(tester), isTrue);
    await gesture.moveTo(centerOf(tester, 'More'));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(host.picks, [2]);
    expect(haptics.selections, 1);
    expect(lifted(tester), isFalse);
    expect(highlight(tester).contains(centerOf(tester, 'More')), isTrue);
  });

  testWidgets('the glass stays under a finger that never stops moving', (
    tester,
  ) async {
    await pump(tester);
    final from = centerOf(tester, 'Hadiths'), to = centerOf(tester, 'More');
    final gesture = await tester.startGesture(from);
    await frames(tester, 4);
    // A real finger reports a new place on every frame.
    for (var i = 1; i <= 30; i++) {
      final finger = Offset.lerp(from, to, i / 30)!;
      await gesture.moveTo(finger);
      await frames(tester, 1);
      if (i > 10) {
        expect(highlight(tester).center.dx, closeTo(finger.dx, 20));
      }
    }
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a slide that ends where it began changes nothing', (
    tester,
  ) async {
    final host = await pump(tester);
    final gesture = await tester.startGesture(centerOf(tester, 'Hadiths'));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(host.picks, isEmpty);
    expect(haptics.selections, 0);
  });

  testWidgets(
    'in Arabic the first section is on the right, and so is a slide',
    (tester) async {
      final host = await pump(tester, direction: TextDirection.rtl);
      final first = centerOf(tester, 'Hadiths');
      expect(first.dx, greaterThan(200));
      expect(highlight(tester).contains(first), isTrue);
      final gesture = await tester.startGesture(first);
      await gesture.moveTo(centerOf(tester, 'Prayer'));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(host.picks, [1]);
      expect(highlight(tester).contains(centerOf(tester, 'Prayer')), isTrue);
    },
  );

  testWidgets('a slide redraws only the sections the glass is over', (
    tester,
  ) async {
    await pump(tester);
    ArtIcon icon(ArtGlyph glyph) => tester.widget(
      find.byWidgetPredicate((w) => w is ArtIcon && w.glyph == glyph),
    );
    final far = _destinations.last.glyph;
    final gesture = await tester.startGesture(centerOf(tester, 'Hadiths'));
    await gesture.moveBy(const Offset(25, 0));
    await frames(tester, 60);
    final farIcon = icon(far), nearIcon = icon(ArtGlyph.hadith);
    await gesture.moveBy(const Offset(15, 0));
    await frames(tester, 3);
    expect(icon(far), same(farIcon));
    expect(icon(ArtGlyph.hadith), isNot(same(nearIcon)));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('one blur on Android, the full lens on iOS, none with increased '
      'contrast', (tester) async {
    await pump(tester);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(LiquidGlassLens), findsNothing);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await pump(tester);
    expect(find.byType(LiquidGlassLens), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
    await pump(
      tester,
      media: const MediaQueryData(size: Size(400, 800), highContrast: true),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(LiquidGlassLens), findsNothing);
    expect(find.byKey(GlassNavigationBar.highlightKey), findsOneWidget);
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
