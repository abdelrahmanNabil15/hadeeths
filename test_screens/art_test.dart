// Renders the lanterns and every greeting card for visual review.
//
//   flutter test test_screens/art_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_card.dart';

void main() {
  setUpAll(() async {
    for (final (family, files) in [
      ('Cairo', ['Cairo.ttf']),
      ('Amiri', ['Amiri-Regular.ttf', 'Amiri-Bold.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(
          Future.value(
            ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync()),
          ),
        );
      }
      await loader.load();
    }
  });

  testWidgets('cards', (tester) async {
    const arabic = GreetingText(
      title: 'رمضان كريم',
      line: 'كل عام وأنتم بخير',
      to: 'إلى أمي الغالية',
      from: 'من أحمد',
      direction: TextDirection.rtl,
      appName: 'سكينة',
    );
    const english = GreetingText(
      title: 'Eid Mubarak',
      line: 'Wishing you a joyful Eid',
      from: 'From Mariam Abdelrahman',
      direction: TextDirection.ltr,
      appName: 'Sakina',
    );
    await tester.runAsync(() async {
      for (final design in GreetingDesign.values) {
        for (final (name, format, text) in [
          ('story', GreetingFormat.story, arabic),
          ('post', GreetingFormat.post, arabic),
          ('en', GreetingFormat.post, english),
        ]) {
          File('build/screens/art/card_${design.name}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(await greetingPng(design, format, text));
        }
      }
    });
  });

  testWidgets('lanterns', (tester) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 1260, 400),
        Paint()..color = const Color(0xFF14224A),
      );
    var x = 110.0;
    for (final light in [1.0, 0.0]) {
      for (final shape in FanousShape.values) {
        canvas
          ..save()
          ..translate(x, 10)
          ..scale(2.1);
        if (light > 0) Fanous.paintGlow(canvas, Fanous.flame, 95);
        Fanous.paint(canvas, shape, light: light);
        canvas.restore();
        x += 208;
      }
    }
    await tester.runAsync(() async {
      final image = await recorder.endRecording().toImage(1260, 400);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/screens/art/lanterns.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
