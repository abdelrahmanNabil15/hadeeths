import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/features/greetings/data/greeting_store_impl.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/pages/greeting_studio_page.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_card.dart';
import 'package:mynewapp/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/greeting_fakes.dart';

Future<void> _open(
  WidgetTester tester,
  FakeGreetingStore store,
  FakeImageSharer sharer, {
  String locale = 'ar',
  bool eid = false,
  double textScale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.light(),
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: GreetingStudioPage(
        store: store,
        sharer: sharer,
        isEid: () async => eid,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

GreetingPreview _card(WidgetTester tester, GreetingDesign design) => tester
    .widgetList<GreetingPreview>(find.byType(GreetingPreview))
    .firstWhere((card) => card.design == design);

Future<void> _share(WidgetTester tester, String label) async {
  await tester.runAsync(() async {
    await tester.tap(find.text(label));
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tester.pump();
      if (tester.widget<FilledButton>(find.byType(FilledButton)).enabled) {
        break;
      }
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the names and the greeting go on the card, which is shared', (
    tester,
  ) async {
    final store = FakeGreetingStore();
    final sharer = FakeImageSharer();
    await _open(tester, store, sharer);
    var text = _card(tester, GreetingDesign.lanterns).text;
    expect(text.title, 'رمضان كريم');
    expect(text.to, isNull);
    expect(text.from, isNull);

    await tester.enterText(find.byType(TextField).first, ' أمي ');
    await tester.enterText(find.byType(TextField).last, 'Mariam');
    await tester.tap(find.text('رمضان مبارك'));
    await tester.pumpAndSettle();
    text = _card(tester, GreetingDesign.lanterns).text;
    expect(text.title, 'رمضان مبارك');
    expect(text.to, 'إلى أمي');
    expect(text.from, 'من Mariam');

    await _share(tester, 'مشاركة');
    expect(sharer.text, 'رمضان مبارك');
    final size = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(sharer.shared.single);
      final image = (await codec.getNextFrame()).image;
      return (image.width, image.height);
    });
    expect(size, (1080, 1920));
    expect(store.choice.from, 'Mariam');
  });

  testWidgets('a swipe changes the design; it and the shape are kept', (
    tester,
  ) async {
    final store = FakeGreetingStore();
    await _open(tester, store, FakeImageSharer(), locale: 'en');
    await tester.drag(find.byType(PageView), const Offset(-250, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    expect(store.choice.design, GreetingDesign.arches);
    expect(store.choice.format, CardFormat.post);
  });

  testWidgets('around Eid its greetings come first', (tester) async {
    await _open(tester, FakeGreetingStore(), FakeImageSharer(), eid: true);
    expect(_card(tester, GreetingDesign.lanterns).text.title, 'عيد مبارك');
    expect(
      tester.getCenter(find.text('عيد مبارك')).dx,
      greaterThan(tester.getCenter(find.text('رمضان كريم')).dx),
    );
  });

  testWidgets('when sharing fails it says so and can be tried again', (
    tester,
  ) async {
    final sharer = FakeImageSharer()..fail = true;
    await _open(tester, FakeGreetingStore(), sharer, locale: 'en');
    await _share(tester, 'Share');
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
      isTrue,
    );
  });

  testWidgets('a screen reader can go through the designs', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, FakeGreetingStore(), FakeImageSharer(), locale: 'en');
    expect(
      find.bySemanticsLabel('Card design: Lanterns, Ramadan Kareem'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('fits a small phone and 200% text', (tester) async {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        await _open(
          tester,
          FakeGreetingStore(),
          FakeImageSharer(),
          locale: locale,
          textScale: scale,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull, reason: '$locale $scale');
      }
    }
  });

  testWidgets('every design holds the longest names in both shapes', (
    tester,
  ) async {
    final long = 'عبد الرحمن ' * 8;
    await tester.runAsync(() async {
      for (final design in GreetingDesign.values) {
        for (final format in CardFormat.values) {
          final png = await greetingPng(
            design,
            format,
            GreetingText(
              title: 'كل عام وأنتم بخير',
              line: 'رمضان مبارك',
              to: long,
              from: long,
              direction: TextDirection.rtl,
              appName: 'سكينة',
            ),
          );
          expect(png.length, greaterThan(10000));
        }
      }
    });
  });

  test(
    'the choice survives a restart, and bad values do not break it',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = GreetingStoreImpl(prefs);
      expect(store.load(), const GreetingChoice());
      const choice = GreetingChoice(
        design: GreetingDesign.glass,
        format: CardFormat.post,
        from: 'أحمد',
      );
      await store.save(choice);
      expect(store.load(), choice);
      await prefs.setString(GreetingStoreImpl.designKey, 'gone');
      await prefs.setInt(GreetingStoreImpl.fromKey, 4);
      expect(store.load(), const GreetingChoice(format: CardFormat.post));
      await store.clear();
      expect(prefs.getKeys(), isEmpty);
    },
  );
}
