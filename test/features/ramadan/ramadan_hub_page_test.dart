import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/widgets/khayameya.dart';
import 'package:mynewapp/core/widgets/ramadan_tent.dart';
import 'package:mynewapp/features/bag/data/bag_repository_impl.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/ramadan/presentation/pages/ramadan_hub_page.dart';
import 'package:mynewapp/features/ramadan/presentation/widgets/ramadan_home_entry.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../../support/time_support.dart';

void main() {
  late UserDatabase database;
  late FakeClock clock;
  late SqliteBagRepository bag;
  late SqliteQadaRepository qada;

  setUp(() {
    database = UserDatabase.inMemory();
    clock = FakeClock(DateTime.utc(2027, 1, 20, 12));
    bag = SqliteBagRepository(database.db, clock: clock);
    qada = SqliteQadaRepository(database.db, clock: clock);
  });
  tearDown(() => database.close());

  Widget stub(String name) => Scaffold(body: Center(child: Text(name)));

  Future<void> show(
    WidgetTester tester,
    Widget Function() home, {
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    double height = 800,
  }) async {
    tester.view.physicalSize = Size(800, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: DigitScope(digits: Digits.western, child: child!),
        ),
        home: home(),
      ),
    );
    await tester.pumpAndSettle();
  }

  RamadanHubPage hub({int? days = 19}) => RamadanHubPage(
    clock: clock,
    bag: bag,
    qada: qada,
    facts: (_) async => (daysToRamadan: days, inShaban: true, inRamadan: false),
    bagPage: (_) => stub('BAG PAGE'),
    qadaPage: (_) => stub('QADA PAGE'),
    imsakiyaPage: (_) => stub('IMSAKIYA PAGE'),
  );

  Widget entry() => Scaffold(
    body: ListView(
      children: [
        RamadanHomeEntry(
          clock: clock,
          bag: bag,
          qada: qada,
          facts: (_) async =>
              (daysToRamadan: 19, inShaban: true, inRamadan: false),
          hubPage: (_) => stub('HUB PAGE'),
          bagPage: (_) => stub('BAG PAGE'),
        ),
      ],
    ),
  );

  for (final locale in ['en', 'ar']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        final name = '$locale ${dark ? 'dark' : 'light'} x$scale';
        testWidgets('hub lays out ($name)', (tester) async {
          await show(tester, hub, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -1500));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
        testWidgets('home entry lays out ($name)', (tester) async {
          await show(tester, entry, locale: locale, dark: dark, scale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('hub lists the items with the days to Ramadan', (tester) async {
    // Tall enough for every item: the list builds only what is on screen.
    await show(tester, hub, height: 1400);
    // The number stands alone in the rosette; the phrase is read out whole.
    expect(find.bySemanticsLabel('Ramadan in 19 days'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('Ramadan bag'), findsOneWidget);
    expect(find.text('Make-up fasts'), findsOneWidget);
    expect(find.text('Imsakiya'), findsOneWidget);
    expect(find.text('Pick a few small habits'), findsOneWidget);
  });

  testWidgets('one and two days are written out in Arabic', (tester) async {
    for (final (days, phrase) in [
      (1, 'رمضان بعد يوم واحد'),
      (2, 'رمضان بعد يومين'),
    ]) {
      await show(
        tester,
        () => KeyedSubtree(
          key: ValueKey(days),
          child: hub(days: days),
        ),
        locale: 'ar',
      );
      expect(find.text(phrase), findsOneWidget);
    }
  });

  testWidgets('with no date to count to, the hub shows no countdown', (
    tester,
  ) async {
    for (final days in [null, 0]) {
      await show(
        tester,
        () => KeyedSubtree(
          key: ValueKey(days),
          child: hub(days: days),
        ),
      );
      expect(find.bySemanticsLabel(RegExp('^Ramadan in')), findsNothing);
      expect(find.text('Ramadan bag'), findsOneWidget);
    }
  });

  testWidgets('hub shows the status each item has', (tester) async {
    await bag.setHabits({BagHabit.wird});
    await qada.setTotal(9);
    // Tall enough for every item: the list builds only what is on screen.
    await show(tester, hub, height: 1400);
    expect(find.bySemanticsLabel(RegExp(r'\. Active$')), findsNWidgets(2));
    expect(find.byType(StitchProgress), findsNWidgets(2));
    expect(find.text('0 of 9 made up'), findsOneWidget);
  });

  testWidgets('a tap lights a lantern and another puts it out', (tester) async {
    await show(tester, hub);
    final lanterns = find.descendant(
      of: find.byType(TentLanterns),
      matching: find.byType(TweenAnimationBuilder<double>),
    );
    List<double?> light() => [
      for (final w in tester.widgetList<TweenAnimationBuilder<double>>(
        lanterns,
      ))
        w.tween.end,
    ];
    expect(light(), [1, 0, 0, 1]);
    await tester.tap(lanterns.at(1));
    await tester.pumpAndSettle();
    expect(light(), [1, 1, 0, 1]);
    await tester.tap(lanterns.at(1));
    await tester.pumpAndSettle();
    expect(light(), [1, 0, 0, 1]);
  });

  testWidgets('an item that is not offered is not listed', (tester) async {
    await show(
      tester,
      () => RamadanHubPage(clock: clock, bagPage: (_) => stub('BAG PAGE')),
    );
    expect(find.text('Ramadan bag'), findsOneWidget);
    expect(find.text('Make-up fasts'), findsNothing);
    expect(find.text('Imsakiya'), findsNothing);
  });

  testWidgets('a tap opens the item and coming back refreshes the status', (
    tester,
  ) async {
    await show(tester, hub, height: 1400);
    await tester.tap(find.text('Ramadan bag'));
    await tester.pumpAndSettle();
    expect(find.text('BAG PAGE'), findsOneWidget);
    await bag.setHabits({BagHabit.wird});
    Navigator.of(tester.element(find.text('BAG PAGE'))).pop();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'\. Active$')), findsOneWidget);
  });

  testWidgets('Home shows the big card in Shaban until the bag is started', (
    tester,
  ) async {
    await show(tester, entry);
    expect(find.text('Prepare your bag'), findsOneWidget);
    expect(find.text('Ramadan preparation'), findsOneWidget);
    await tester.tap(find.text('Prepare your bag'));
    await tester.pumpAndSettle();
    expect(find.text('BAG PAGE'), findsOneWidget);
  });

  testWidgets('the whole big card opens the bag, not only its button', (
    tester,
  ) async {
    await show(tester, entry);
    await tester.tap(find.text('Ramadan bag'));
    await tester.pumpAndSettle();
    expect(find.text('BAG PAGE'), findsOneWidget);
  });

  testWidgets('Home keeps only the small row once the bag is started', (
    tester,
  ) async {
    await bag.setHabits({BagHabit.wird});
    await show(tester, entry);
    expect(find.text('Prepare your bag'), findsNothing);
    await tester.tap(find.text('Ramadan preparation'));
    await tester.pumpAndSettle();
    expect(find.text('HUB PAGE'), findsOneWidget);
  });
}
