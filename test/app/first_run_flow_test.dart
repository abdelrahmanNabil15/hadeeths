import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/core/permissions/permission_gateway.dart';
import 'package:mynewapp/core/widgets/status_banner.dart';
import 'package:mynewapp/features/adhan_sounds/domain/adhan_library.dart';
import 'package:mynewapp/features/home/presentation/pages/today_page.dart';
import 'package:mynewapp/features/onboarding/presentation/pages/first_run_page.dart';
import 'package:mynewapp/features/prayer_times/domain/location_service.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_preferences.dart';
import 'package:mynewapp/features/prayer_times/domain/reminder_settings.dart';

import '../support/adhan_fakes.dart';
import '../support/fake_backend.dart';
import '../support/prayer_fakes.dart';
import '../support/test_app.dart';

const _features = FeatureFlags(prayer: true, adhanSounds: true);

Future<void> _open(
  WidgetTester tester,
  PrayerFixture fixture, {
  String locale = 'en',
  FeatureFlags features = _features,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    FakeBackend(),
    locale: locale,
    features: features,
    prayer: fixture.services,
    firstRun: true,
  );
}

PrayerPreferences _savedCairo() {
  final cairo = realCityCatalog().cities.firstWhere((c) => c.nameEn == 'Cairo');
  return PrayerPreferences().withLocation(cairo.toLocation('en'));
}

Future<void> _chooseCairo(WidgetTester tester) async {
  await tapVisible(tester, find.text('Choose a city'));
  await tester.enterText(find.byType(TextField), 'cairo');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cairo').last);
  await tester.pumpAndSettle();
}

ReminderSettings _saved(PrayerFixture f) => f.preferences.stored.reminders;

void main() {
  group('first run', () {
    testWidgets('opens before the app while no place is saved', (tester) async {
      await _open(tester, PrayerFixture());
      expect(find.byType(FirstRunPage), findsOneWidget);
      expect(find.text('Welcome to Sakina'), findsOneWidget);
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.text('Where do you pray?'), findsOneWidget);
      expect(find.textContaining('stays on your phone'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('a saved place opens the app directly', (tester) async {
      await _open(tester, PrayerFixture(saved: _savedCairo()));
      expect(find.byType(FirstRunPage), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(TodayPage), findsOneWidget);
    });

    testWidgets('not offered without the prayer section', (tester) async {
      await _open(
        tester,
        PrayerFixture(),
        features: const FeatureFlags(quran: true),
      );
      expect(find.byType(FirstRunPage), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets(
      '"Use my location" asks the system at once: the page is the explanation',
      (tester) async {
        final f = PrayerFixture();
        await _open(tester, f);
        await tapVisible(tester, find.text('Use my location'));
        expect(find.byType(AlertDialog), findsNothing);
        expect(f.gateway.requested, [AppPermission.location]);
        expect(f.preferences.stored.location, isNotNull);
        expect(find.text('Step 2 of 2'), findsOneWidget);
        expect(find.text('Never miss a prayer'), findsOneWidget);
        // A place read from the phone has no name.
        expect(find.textContaining('begins where you are'), findsOneWidget);
        expect(find.text("Today's times"), findsOneWidget);
        for (final name in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
          expect(find.text(name), findsOneWidget);
        }
        // Nothing is switched on before the user says so.
        expect(_saved(f).enabled, isFalse);
        expect(
          f.gateway.requested,
          isNot(contains(AppPermission.notifications)),
        );
      },
    );

    testWidgets('a refused location says why and offers the city instead', (
      tester,
    ) async {
      final f = PrayerFixture()
        ..gateway.onRequest[AppPermission.location] = PermissionState.denied;
      await _open(tester, f);
      await tapVisible(tester, find.text('Use my location'));
      expect(find.byType(StatusBanner), findsOneWidget);
      expect(find.text('Step 1 of 2'), findsOneWidget);
      await _chooseCairo(tester);
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.textContaining('in Cairo'), findsOneWidget);
    });

    testWidgets('location services off: offers their settings', (tester) async {
      final f = PrayerFixture(
        position: const LocationFailed(LocationProblem.serviceDisabled),
      );
      await _open(tester, f);
      await tapVisible(tester, find.text('Use my location'));
      expect(find.byType(StatusBanner), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
    });

    testWidgets(
      'reminders: one tap turns on the short adhan, salawat and exact timing',
      (tester) async {
        final adhan = FakeAdhanLibrary();
        final f = PrayerFixture(adhan: adhan);
        await _open(tester, f);
        await _chooseCairo(tester);
        expect(find.text('The adhan at prayer time'), findsOneWidget);
        expect(find.textContaining('Ali bin Ahmed Mulla'), findsOneWidget);
        expect(find.text('Salawat on the Prophet ﷺ'), findsOneWidget);
        expect(find.text('Exact timing'), findsOneWidget);
        expect(f.gateway.requested, isEmpty);

        await tapVisible(tester, find.text('Turn on reminders'));

        expect(f.gateway.requested, [
          AppPermission.notifications,
          AppPermission.exactAlarms,
        ]);
        final saved = _saved(f);
        expect(saved.enabled, isTrue);
        expect(saved.adhanId, 'mulla');
        expect(saved.fullAdhan, isFalse);
        expect(saved.exactTiming, isTrue);
        expect(saved.salawat.enabled, isTrue);
        expect(saved.prayers, ReminderSettings.defaultPrayers);
        // The recording is fetched, then the reminders are planned again with it.
        expect(adhan.downloads, ['mulla']);
        final sounds = f.notifications.held.values
            .map((n) => n.content.customSound?.id)
            .whereType<String>();
        expect(sounds, contains('mulla'));
        // Then the app opens.
        expect(find.byType(FirstRunPage), findsNothing);
        expect(find.byType(TodayPage), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
      },
    );

    testWidgets('what is switched off stays off', (tester) async {
      final adhan = FakeAdhanLibrary();
      final f = PrayerFixture(adhan: adhan);
      await _open(tester, f);
      await _chooseCairo(tester);
      await tapVisible(tester, find.text('The adhan at prayer time'));
      await tapVisible(tester, find.text('Salawat on the Prophet ﷺ'));
      await tapVisible(tester, find.text('Exact timing'));
      await tapVisible(tester, find.text('Turn on reminders'));

      expect(f.gateway.requested, [AppPermission.notifications]);
      final saved = _saved(f);
      expect(saved.enabled, isTrue);
      expect(saved.adhanId, isNull);
      expect(saved.exactTiming, isFalse);
      expect(saved.salawat.enabled, isFalse);
      expect(adhan.downloads, isEmpty);
    });

    testWidgets('no adhan offered on this phone: the phone sound is kept', (
      tester,
    ) async {
      final f = PrayerFixture(adhan: FakeAdhanLibrary()..supported = false);
      await _open(tester, f);
      await _chooseCairo(tester);
      expect(find.text('The adhan at prayer time'), findsNothing);
      await tapVisible(tester, find.text('Turn on reminders'));
      expect(_saved(f).enabled, isTrue);
      expect(_saved(f).adhanId, isNull);
      expect(_saved(f).salawat.enabled, isTrue);
    });

    testWidgets('an adhan download that fails leaves the phone sound', (
      tester,
    ) async {
      final adhan = FakeAdhanLibrary()..fail = AdhanDownloadFailure.network;
      final f = PrayerFixture(adhan: adhan);
      await _open(tester, f);
      await _chooseCairo(tester);
      await tapVisible(tester, find.text('Turn on reminders'));
      expect(_saved(f).adhanId, 'mulla');
      // Not on the phone: the notification gateway falls back to the phone's sound.
      expect(adhan.downloads, ['mulla']);
      expect(await adhan.uriFor('mulla'), isNull);
      expect(find.byType(TodayPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'refused notifications: says so, keeps reminders off, "Not now" opens the app',
      (tester) async {
        final f = PrayerFixture(adhan: FakeAdhanLibrary())
          ..gateway.onRequest[AppPermission.notifications] =
              PermissionState.denied;
        await _open(tester, f);
        await _chooseCairo(tester);
        await tapVisible(tester, find.text('Turn on reminders'));
        expect(find.textContaining("Notifications weren't allowed"), findsOne);
        expect(find.textContaining('“Prayer”, then “Reminders”'), findsOne);
        expect(_saved(f).enabled, isFalse);
        expect(find.byType(FirstRunPage), findsOneWidget);

        await tapVisible(tester, find.text('Not now'));
        expect(find.byType(TodayPage), findsOneWidget);
        expect(_saved(f).enabled, isFalse);
        expect(_saved(f).salawat.enabled, isFalse);
      },
    );

    testWidgets('refused for good: offers the settings', (tester) async {
      final f = PrayerFixture(
        permissions: {
          for (final p in AppPermission.values) p: PermissionState.denied,
          AppPermission.notifications: PermissionState.permanentlyDenied,
        },
      );
      await _open(tester, f);
      await _chooseCairo(tester);
      await tapVisible(tester, find.text('Turn on reminders'));
      expect(f.gateway.requested, isEmpty);
      await tapVisible(tester, find.text('Open settings'));
      expect(f.gateway.settingsOpened, 1);
    });

    testWidgets(
      'iPhone: no exact timing to ask for',
      (tester) async {
        final f = PrayerFixture(adhan: FakeAdhanLibrary());
        await _open(tester, f);
        await _chooseCairo(tester);
        expect(find.text('Exact timing'), findsNothing);
        await tapVisible(tester, find.text('Turn on reminders'));
        expect(f.gateway.requested, [AppPermission.notifications]);
        expect(_saved(f).exactTiming, isFalse);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('Arabic: the steps in Arabic with Arabic numerals', (
      tester,
    ) async {
      await _open(tester, PrayerFixture(), locale: 'ar');
      expect(find.text('أهلًا بك في سكينة'), findsOneWidget);
      expect(find.text('الخطوة ١ من ٢'), findsOneWidget);
      expect(find.text('أين تصلّي؟'), findsOneWidget);
      await tapVisible(tester, find.text('استخدم موقعي'));
      expect(find.text('الخطوة ٢ من ٢'), findsOneWidget);
      expect(find.text('لا تفُتك صلاة'), findsOneWidget);
      expect(
        find.text('الأذان عند دخول الوقت'),
        findsNothing,
      ); // no adhan library
      expect(find.text('الصلاة على النبي ﷺ'), findsOneWidget);
    });

    testWidgets('the step titles are headings', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, PrayerFixture());
      expect(
        tester.getSemantics(find.text('Where do you pray?')),
        matchesSemantics(isHeader: true, label: 'Where do you pray?'),
      );
      handle.dispose();
    });

    for (final locale in ['ar', 'en']) {
      testWidgets('$locale: 200% text on a small phone', (tester) async {
        final f = PrayerFixture(adhan: FakeAdhanLibrary());
        await pumpApp(
          tester,
          FakeBackend(),
          locale: locale,
          features: _features,
          prayer: f.services,
          firstRun: true,
        );
        useSmallPhone(tester, textScale: 2.0);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tapVisible(
          tester,
          find.text(locale == 'ar' ? 'استخدم موقعي' : 'Use my location'),
        );
        expect(tester.takeException(), isNull);
        expect(
          find.text(locale == 'ar' ? 'شغّل التذكيرات' : 'Turn on reminders'),
          findsOneWidget,
        );
        await tapVisible(
          tester,
          find.text(locale == 'ar' ? 'شغّل التذكيرات' : 'Turn on reminders'),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(TodayPage), findsOneWidget);
      });
    }

    testWidgets('buttons are large enough to tap', (tester) async {
      await _open(tester, PrayerFixture(adhan: FakeAdhanLibrary()));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await _chooseCairo(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });
}
