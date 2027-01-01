import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/domain/quran_text.dart';
import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/nature_scene.dart';
import 'package:mynewapp/features/verse_video/presentation/state/verse_video_cubit.dart';
import 'package:mynewapp/features/verse_video/presentation/video_labels.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

void main() {
  final occasions = VideoStyle.of(VideoFamily.occasions);

  test('every occasion has verses that are in the mushaf, and a picture', () {
    final text = QuranText.parseTanzil(
      File('assets/quran/quran-uthmani.txt').readAsStringSync(),
    );
    expect(occasionPassages.keys, occasions);
    for (final MapEntry(key: style, value: passages)
        in occasionPassages.entries) {
      expect(passages, isNotEmpty);
      expect(style.picture, isNot(style));
      expect(NatureShot.all, contains(style.picture));
      for (final passage in passages) {
        expect(passage.last, lessThanOrEqualTo(text.versesIn(passage.sura)));
        final words = [
          for (var n = passage.first; n <= passage.last; n++)
            ...text.verse(passage.sura, n).text.split(' '),
        ];
        expect(words.length, lessThan(VerseVideoCubit.mostWords));
      }
    }
  });

  test('the nearest occasion is offered first', () {
    expect(const OccasionDay().nearest, VideoStyle.friday);
    expect(const OccasionDay(daysToRamadan: 38).nearest, VideoStyle.ramadan);
    expect(
      const OccasionDay(daysToRamadan: 38, friday: true).nearest,
      VideoStyle.friday,
    );
    expect(const OccasionDay(daysToRamadan: 300).nearest, VideoStyle.friday);
    expect(const OccasionDay(inRamadan: true).nearest, VideoStyle.ramadan);
    expect(
      const OccasionDay(inRamadan: true, inLastTen: true, friday: true).nearest,
      VideoStyle.lastTen,
    );
    expect(
      const OccasionDay(inRamadan: true, inLastTen: true, eid: true).nearest,
      VideoStyle.eidFitr,
    );
  });

  test('days are counted only while Ramadan is near', () async {
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    (String, String)? count(int? days) => ar
        .occasionTitle(
          VideoStyle.ramadan,
          OccasionDay(daysToRamadan: days),
          (n) => '$n',
        )!
        .count;
    expect(count(38), ('39', '38'));
    expect(count(9), ('10', '9'));
    expect(count(1), ('2', '1'));
    for (final none in [null, 0, 100]) {
      expect(count(none), isNull);
    }
    expect(ar.verseVideoRamadanDays(38), startsWith('يومًا'));
    expect(ar.verseVideoRamadanDays(9), startsWith('أيام'));
    expect(
      ar.occasionTitle(VideoStyle.sea, const OccasionDay(), (n) => ''),
      isNull,
    );
  });

  test('each occasion has a title in both languages', () async {
    for (final code in ['ar', 'en']) {
      final l10n = await AppLocalizations.delegate.load(Locale(code));
      for (final style in occasions) {
        final title = l10n.occasionTitle(
          style,
          const OccasionDay(),
          (n) => '',
        )!;
        expect(title.lines, isNotEmpty);
        expect(title.blessing, style == VideoStyle.friday);
      }
    }
  });
}
