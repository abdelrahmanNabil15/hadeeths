import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';

class _CountingHaptics implements Haptics {
  int selections = 0;

  @override
  void selection() => selections++;

  @override
  void alignment() {}
}

Widget _wrap(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool highContrast = false,
  bool disableAnimations = false,
}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        highContrast: highContrast,
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(child: SizedBox(width: 300, child: child)),
        ),
      ),
    ),
  ),
);

class _SwitchHost extends StatefulWidget {
  const _SwitchHost({this.haptics = const SystemHaptics()});

  final Haptics haptics;

  @override
  State<_SwitchHost> createState() => _SwitchHostState();
}

class _SwitchHostState extends State<_SwitchHost> {
  bool on = false;

  @override
  Widget build(BuildContext context) => Align(
    child: AppSwitch(
      value: on,
      haptics: widget.haptics,
      onChanged: (value) => setState(() => on = value),
    ),
  );
}

class _SliderHost extends StatefulWidget {
  const _SliderHost({this.divisions});

  final int? divisions;

  @override
  State<_SliderHost> createState() => _SliderHostState();
}

class _SliderHostState extends State<_SliderHost> {
  double value = 0;

  @override
  Widget build(BuildContext context) => AppSlider(
    value: value,
    divisions: widget.divisions,
    label: 'Volume',
    semanticValue: (value) => '${(value * 100).round()}%',
    onChanged: (next) => setState(() => value = next),
  );
}

bool _switchOn(WidgetTester tester) =>
    tester.state<_SwitchHostState>(find.byType(_SwitchHost)).on;

double _sliderValue(WidgetTester tester) =>
    tester.state<_SliderHostState>(find.byType(_SliderHost)).value;

/// A drag in small steps, as a finger moves; the glass slider tells a tap from a drag by distance.
Future<void> _slide(WidgetTester tester, Offset from, double dx) async {
  final gesture = await tester.startGesture(from);
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(Offset(dx / 10, 0));
    await tester.pump(const Duration(milliseconds: 30));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  group('AppSwitch', () {
    testWidgets('is glass by default and toggles on tap', (tester) async {
      await tester.pumpWidget(_wrap(const _SwitchHost()));
      expect(find.byType(LiquidGlassSwitch), findsOneWidget);
      expect(find.byType(Switch), findsNothing);

      await tester.tap(find.byType(LiquidGlassSwitch));
      await tester.pumpAndSettle();
      expect(_switchOn(tester), isTrue);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('tells a screen reader its state, and toggles from it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(const _SwitchHost()));
      expect(
        tester.getSemantics(find.byType(AppSwitch)),
        isSemantics(
          hasToggledState: true,
          isToggled: false,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(
        find.semantics.byFlag(SemanticsFlag.hasToggledState),
      );
      await tester.pumpAndSettle();
      expect(_switchOn(tester), isTrue);
      expect(
        tester.getSemantics(find.byType(AppSwitch)),
        isSemantics(hasToggledState: true, isToggled: true),
      );
      handle.dispose();
    });

    testWidgets('is mirrored in Arabic, so "on" is at the start side', (
      tester,
    ) async {
      Transform flipOf() => tester.widget<Transform>(
        find
            .ancestor(
              of: find.byType(LiquidGlassSwitch),
              matching: find.byType(Transform),
            )
            .first,
      );

      await tester.pumpWidget(_wrap(const _SwitchHost()));
      expect(flipOf().transform.entry(0, 0), 1);

      await tester.pumpWidget(
        _wrap(const _SwitchHost(), direction: TextDirection.rtl),
      );
      expect(flipOf().transform.entry(0, 0), -1);
    });

    testWidgets('disabled, it is faded, ignores touches and says so', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(const Align(child: AppSwitch(value: true, onChanged: null))),
      );
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(
                of: find.byType(LiquidGlassSwitch),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        0.4,
      );
      expect(
        tester.getSemantics(find.byType(AppSwitch)),
        isSemantics(
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      await tester.tap(find.byType(LiquidGlassSwitch), warnIfMissed: false);
      await tester.pumpAndSettle();
      handle.dispose();
    });

    for (final (name, contrast, still) in [
      ('increase contrast', true, false),
      ('remove animations', false, true),
    ]) {
      testWidgets('with "$name" it is the solid Material switch', (
        tester,
      ) async {
        final haptics = _CountingHaptics();
        await tester.pumpWidget(
          _wrap(
            _SwitchHost(haptics: haptics),
            highContrast: contrast,
            disableAnimations: still,
          ),
        );
        expect(find.byType(LiquidGlassSwitch), findsNothing);
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(_switchOn(tester), isTrue);
        expect(haptics.selections, 1);
      });
    }
  });

  group('AppSlider', () {
    testWidgets('follows a drag and comes to rest', (tester) async {
      await tester.pumpWidget(_wrap(const _SliderHost()));
      final slider = find.byType(LiquidGlassSlider);
      await _slide(
        tester,
        tester.getCenter(slider) - const Offset(100, 0),
        200,
      );
      expect(_sliderValue(tester), greaterThan(0.8));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('goes quiet after a quick flick', (tester) async {
      await tester.pumpWidget(_wrap(const _SliderHost()));
      await tester.drag(find.byType(LiquidGlassSlider), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(_sliderValue(tester), 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('with divisions, every value it reports is a step', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const _SliderHost(divisions: 4)));
      final slider = find.byType(LiquidGlassSlider);
      await _slide(
        tester,
        tester.getCenter(slider) - const Offset(100, 0),
        110,
      );
      final value = _sliderValue(tester);
      expect(value * 4, closeTo((value * 4).roundToDouble(), 1e-9));
      expect(value, greaterThan(0));
    });

    testWidgets('in Arabic, dragging towards the left raises it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const _SliderHost(), direction: TextDirection.rtl),
      );
      final slider = find.byType(LiquidGlassSlider);
      await _slide(
        tester,
        tester.getCenter(slider) + const Offset(100, 0),
        -200,
      );
      expect(_sliderValue(tester), greaterThan(0.8));
    });

    testWidgets('is adjustable with a screen reader, a step at a time', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(const _SliderHost(divisions: 4)));
      expect(
        tester.getSemantics(find.byType(AppSlider)),
        isSemantics(
          isSlider: true,
          label: 'Volume',
          value: '0%',
          increasedValue: '25%',
          hasIncreaseAction: true,
          hasDecreaseAction: false,
        ),
      );

      tester.semantics.increase(find.semantics.byLabel('Volume'));
      await tester.pumpAndSettle();
      expect(_sliderValue(tester), 0.25);
      expect(
        tester.getSemantics(find.byType(AppSlider)),
        isSemantics(
          value: '25%',
          increasedValue: '50%',
          decreasedValue: '0%',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );

      tester.semantics.decrease(find.semantics.byLabel('Volume'));
      await tester.pumpAndSettle();
      expect(_sliderValue(tester), 0);
      handle.dispose();
    });

    testWidgets('with "increase contrast" it is the Material slider', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const _SliderHost(divisions: 4), highContrast: true),
      );
      expect(find.byType(LiquidGlassSlider), findsNothing);
      await tester.tap(find.byType(Slider));
      await tester.pumpAndSettle();
      expect(_sliderValue(tester), 0.5);
    });
  });
}
