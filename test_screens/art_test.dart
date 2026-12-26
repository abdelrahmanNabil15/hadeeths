// Renders the lanterns and every greeting card for visual review.
//
//   flutter test test_screens/art_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_card.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/sura_names.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/mushaf_verses.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_painter.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

void main() {
  setUpAll(() async {
    for (final (family, files) in [
      ('Cairo', ['Cairo.ttf']),
      ('Amiri', ['Amiri-Regular.ttf', 'Amiri-Bold.ttf']),
      ('KFGQPCHafs', ['UthmanicHafs1Ver18.ttf']),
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

  testWidgets('verse cards', (tester) async {
    final lines = MushafLines.parse(
      File('assets/quran/mushaf-madinah-lines.txt').readAsStringSync(),
    );
    await tester.runAsync(() async {
      for (final page in [2, 571, 604]) {
        final png = await VerseCardPainter(
          design: VerseCardDesign.mushaf,
          format: CardFormat.story,
          text: MushafSheet.of(lines, page, width: 312, family: (_) => null),
          page: 0,
          labels: VerseCardLabels(
            sura: 71,
            reference: '',
            invitation: '',
            published: 'تم النشر بواسطة تطبيق سكينة',
            juz: 'الجزء 29',
            suraName: 'سورة نوح',
            direction: TextDirection.rtl,
          ),
        ).png();
        File('build/screens/art/verse_page_$page.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png);
      }
      for (final design in VerseCardDesign.values) {
        for (final (name, format, sura, from, to) in [
          ('nuh', CardFormat.story, 71, 24, 24),
          ('nuhs', CardFormat.story, 71, 23, 28),
          ('story', CardFormat.story, 94, 5, 5),
          ('kursi', CardFormat.story, 2, 255, 255),
          ('post', CardFormat.post, 112, 1, 4),
          ('long', CardFormat.post, 2, 282, 282),
        ]) {
          final verses = MushafVerses.of(
            lines,
            sura: sura,
            from: from,
            to: to,
            room: VerseCardLayout.of(design, format).room,
            family: (_) => null,
            largest: design == VerseCardDesign.mushaf ? 22 : 40,
          )!;
          final pages = verses.pageCount;
          final png = await VerseCardPainter(
            design: design,
            format: format,
            text: verses,
            page: pages - 1,
            labels: VerseCardLabels(
              published: 'تم النشر بواسطة تطبيق سكينة',
              sura: sura,
              reference: 'سورة ${SuraNames.arabic(sura)} · الآية $from',
              invitation: 'حمّل سكينة · أندرويد وآيفون',
              direction: TextDirection.rtl,
              page: pages == 1 ? null : '$pages/$pages',
            ),
          ).png();
          File('build/screens/art/verse_${design.name}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png);
        }
      }
    });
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
          ('story', CardFormat.story, arabic),
          ('post', CardFormat.post, arabic),
          ('en', CardFormat.post, english),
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
