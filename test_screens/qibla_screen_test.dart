// Renders the Qibla screen for visual review (not part of the normal test run).
//
//   flutter test test_screens/qibla_screen_test.dart
//
// Images land in `build/screens/qibla/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

import '../test/app/live_compass_flow_test.dart' as flow;

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', ['assets/fonts/Cairo.ttf']);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        'D:/StudioProjects/Flutter/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  for (final (name, locale, theme, scale) in [
    ('ar_light', 'ar', ThemePreference.light, 1.0),
    ('ar_dark', 'ar', ThemePreference.dark, 1.0),
    ('en_light', 'en', ThemePreference.light, 1.0),
    ('ar_light_200', 'ar', ThemePreference.light, 2.0),
  ]) {
    for (final (state, turn, field) in [
      ('off', null, 1.0),
      ('turning', 62.0, 1.0),
      ('aligned', 1.0, 1.0),
      ('disturbed', 62.0, 3.0),
    ]) {
      testWidgets('$state $name', (tester) async {
        final f = await flow.openQibla(
          tester,
          locale: locale,
          settings: AppSettings(theme: theme),
        );
        tester.view.physicalSize = Size(768, scale > 1 ? 2800 : 1800);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        if (turn != null) {
          await tester.tap(
            find.text(locale == 'ar' ? 'استخدم البوصلة' : 'Use the compass'),
          );
          await tester.pump();
          f.compass.emit(
            flow.facing((flow.bearing - turn) % 360, fieldScale: field),
          );
          await tester.pump();
          await tester.pumpAndSettle();
        }
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            Offset.zero & tester.view.physicalSize,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/screens/qibla/${state}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
