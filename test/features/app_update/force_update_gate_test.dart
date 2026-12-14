import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/platform/review_gateway.dart';
import 'package:mynewapp/features/app_update/domain/update_gateway.dart';
import 'package:mynewapp/features/app_update/presentation/force_update_gate.dart';
import 'package:mynewapp/l10n/l10n.dart';

class _Gateway implements UpdateGateway {
  _Gateway(this.answer);
  bool answer;
  int asked = 0;
  @override
  Future<bool> updateRequired() async {
    asked++;
    return answer;
  }
}

class _Store implements ReviewGateway {
  int opened = 0;
  @override
  bool get canOpenStoreListing => true;
  @override
  Future<bool> isAvailable() async => false;
  @override
  Future<void> openStoreListing() async => opened++;
  @override
  Future<void> requestReview() async {}
}

Widget _app(UpdateGateway gateway, ReviewGateway store) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: ForceUpdateGate(
    gateway: gateway,
    store: store,
    child: const Scaffold(body: Text('the app')),
  ),
);

void main() {
  test('only a build below a positive minimum is too old', () {
    expect(buildTooOld(installed: 5, minimum: 6), isTrue);
    expect(buildTooOld(installed: 6, minimum: 6), isFalse);
    expect(buildTooOld(installed: 7, minimum: 6), isFalse);
    expect(buildTooOld(installed: 1, minimum: 0), isFalse);
    expect(buildTooOld(installed: 1, minimum: -3), isFalse);
  });

  testWidgets('shows the app when no update is required', (tester) async {
    await tester.pumpWidget(_app(_Gateway(false), _Store()));
    await tester.pump();
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Update required'), findsNothing);
  });

  testWidgets('replaces the app with the update page and opens the store', (
    tester,
  ) async {
    final store = _Store();
    await tester.pumpWidget(_app(_Gateway(true), store));
    await tester.pump();
    expect(find.text('the app'), findsNothing);
    expect(find.text('Update required'), findsOneWidget);
    await tester.tap(find.text('Update now'));
    expect(store.opened, 1);
  });

  testWidgets('checks again when the app comes back to the foreground', (
    tester,
  ) async {
    final gateway = _Gateway(false);
    await tester.pumpWidget(_app(gateway, _Store()));
    await tester.pump();
    gateway.answer = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(gateway.asked, 2);
    expect(find.text('Update required'), findsOneWidget);
  });
}
