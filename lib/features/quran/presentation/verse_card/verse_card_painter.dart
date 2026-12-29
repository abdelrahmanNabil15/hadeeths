import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/core/widgets/app_mark.dart';
import 'package:mynewapp/core/widgets/app_qr.dart';
import 'package:mynewapp/core/widgets/card_art.dart';
import 'package:mynewapp/core/widgets/fanous.dart';
import 'package:mynewapp/features/home/domain/sky_timeline.dart';
import 'package:mynewapp/features/home/presentation/widgets/home_sky.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/mushaf_verses.dart';
import 'package:mynewapp/features/quran/presentation/verse_card/verse_card_text.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';

/// What stands around the verses on a card.
@immutable
class VerseCardLabels {
  const VerseCardLabels({
    required this.sura,
    required this.reference,
    required this.invitation,
    required this.direction,
    required this.published,
    this.juz,
    this.suraName,
    this.suraNames,
    this.credit,
    this.page,
  });

  final int sura;

  /// The sura and the verse numbers, in the interface language.
  final String reference;

  /// Beside the code: the app's name and where it can be had.
  final String invitation;

  /// At the foot of the mushaf card, between the app's icon and the code.
  final String published;

  /// The juz and the sura over a whole page; null when the card holds chosen verses.
  final String? juz;
  final String? suraName;
  final TextDirection direction;

  /// The mushaf's sura-name font, once loaded.
  final String? suraNames;

  /// The text's source, when its terms ask for it on the card.
  final String? credit;

  /// Which of several cards this is, such as "2/3"; null when there is only one.
  final String? page;

  @override
  bool operator ==(Object other) =>
      other is VerseCardLabels &&
      other.sura == sura &&
      other.reference == reference &&
      other.invitation == invitation &&
      other.direction == direction &&
      other.published == published &&
      other.juz == juz &&
      other.suraName == suraName &&
      other.suraNames == suraNames &&
      other.credit == credit &&
      other.page == page;

  @override
  int get hashCode => Object.hash(
    sura,
    reference,
    invitation,
    direction,
    published,
    juz,
    suraName,
    suraNames,
    credit,
    page,
  );
}

/// Where a design keeps its plain field for the verses, and its inks.
class VerseCardLayout {
  const VerseCardLayout({
    required this.top,
    required this.bottom,
    required this.width,
    required this.ink,
    required this.accent,
    required this.foot,
  });

  /// The field for the verses, in the card's own pixels.
  final double top;
  final double bottom;
  final double width;
  final Color ink;

  /// The verse numbers and the words beside the code.
  final Color accent;

  /// The middle of the last block: the code, the reference and the app's name.
  final double foot;

  Size get room => Size(width, bottom - top);

  static VerseCardLayout of(VerseCardDesign design, CardFormat format) {
    final h = format.height;
    final story = format == CardFormat.story;
    return switch (design) {
      // Its card is as tall as its verses, up to about a page of them.
      VerseCardDesign.mushaf => const VerseCardLayout(
        top: 0,
        bottom: 620,
        width: 312,
        ink: Color(0xFF14110C),
        accent: Color(0xFF8A5A1C),
        foot: 0,
      ),
      VerseCardDesign.night => VerseCardLayout(
        top: story ? 140 : 82,
        bottom: h - (story ? 176 : 122),
        width: 312,
        ink: const Color(0xFFFFFBF0),
        accent: const Color(0xFFF7D78A),
        foot: h - 42,
      ),
      VerseCardDesign.mihrab => VerseCardLayout(
        top: story ? 164 : 112,
        bottom: h - 86,
        width: 242,
        ink: const Color(0xFF2B1420),
        accent: const Color(0xFF8E2F2A),
        foot: h - 48,
      ),
      VerseCardDesign.emerald => VerseCardLayout(
        top: story ? 72 : 58,
        bottom: h - (story ? 116 : 112),
        width: 262,
        ink: const Color(0xFFFFFBF0),
        accent: const Color(0xFFF7D78A),
        foot: h - (story ? 82 : 80),
      ),
      VerseCardDesign.dawn => VerseCardLayout(
        top: story ? 76 : 40,
        bottom: h - (story ? 176 : 122),
        width: 280,
        ink: const Color(0xFFFFFDF7),
        accent: const Color(0xFFFFE0A3),
        foot: h - 42,
      ),
      VerseCardDesign.ivory => VerseCardLayout(
        top: story ? 150 : 92,
        bottom: h - (story ? 112 : 94),
        width: 304,
        ink: const Color(0xFF10362B),
        accent: const Color(0xFF835B14),
        foot: h - (story ? 66 : 56),
      ),
      VerseCardDesign.light => VerseCardLayout(
        top: story ? 204 : 116,
        bottom: h - (story ? 104 : 88),
        width: 312,
        ink: const Color(0xFFFFFBF0),
        accent: const Color(0xFFF7D184),
        foot: h - (story ? 58 : 46),
      ),
    };
  }
}

/// Paints one verse card on a field 360 wide. The ornament keeps to the edges: behind the verses
/// there is only plain colour.
class VerseCardPainter extends CustomPainter {
  const VerseCardPainter({
    required this.design,
    required this.format,
    required this.text,
    required this.page,
    required this.labels,
  });

  final VerseCardDesign design;
  final CardFormat format;
  final VerseCardBody text;
  final int page;
  final VerseCardLabels labels;

  /// The card as a PNG, three pixels to one.
  Future<Uint8List> png() async {
    final size = this.size;
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder)..scale(3), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * 3).round(),
      (size.height * 3).round(),
    );
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  static const _foot = 78.0;

  /// The card's own size. The mushaf card fits its verses; the others keep to [format].
  Size get size => design == VerseCardDesign.mushaf
      ? Size(360, (_top + text.heightOf(page) + 14 + _foot).ceilToDouble())
      : Size(format.width, format.height);

  /// Where the mushaf card's verses begin: under the sura's band, or a whole page's heading.
  double get _top => labels.juz == null ? 84 : 46;

  /// Two colours of the design, for what lies behind the card on the page.
  static (Color, Color) mood(VerseCardDesign design) => switch (design) {
    VerseCardDesign.mushaf => (
      const Color(0xFF0B4A3A),
      const Color(0xFF5B4522),
    ),
    VerseCardDesign.night => (const Color(0xFF0B1638), const Color(0xFF3B2A5C)),
    VerseCardDesign.mihrab => (
      const Color(0xFF0B3340),
      const Color(0xFF8A4B3C),
    ),
    VerseCardDesign.emerald => (
      const Color(0xFF06382C),
      const Color(0xFF0C5B45),
    ),
    VerseCardDesign.dawn => (const Color(0xFF2B2A5C), const Color(0xFFA8553F)),
    VerseCardDesign.ivory => (const Color(0xFF6D5B3A), const Color(0xFF2F4A3E)),
    VerseCardDesign.light => (const Color(0xFF07080F), const Color(0xFF3A2A12)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.width / this.size.width);
    final field = this.size;
    final layout = VerseCardLayout.of(design, format);
    final story = format == CardFormat.story;
    switch (design) {
      case VerseCardDesign.mushaf:
        _mushaf(canvas, field, layout);
        canvas.restore();
        return;
      case VerseCardDesign.night:
        _night(canvas, field, story);
      case VerseCardDesign.mihrab:
        _mihrab(canvas, field, story);
      case VerseCardDesign.emerald:
        _emerald(canvas, field);
      case VerseCardDesign.dawn:
        _dawn(canvas, field, layout);
      case VerseCardDesign.ivory:
        _ivory(canvas, field, story);
      case VerseCardDesign.light:
        _light(canvas, field, story);
    }
    _write(canvas, field, layout);
    canvas.restore();
  }

  @override
  bool shouldRepaint(VerseCardPainter old) =>
      old.design != design ||
      old.format != format ||
      old.text != text ||
      old.page != page ||
      old.labels != labels;

  // --- The words ---------------------------------------------------------------------------

  void _write(Canvas canvas, Size size, VerseCardLayout l) {
    text.paint(
      canvas,
      page,
      Rect.fromLTRB(
        (size.width - l.width) / 2,
        l.top,
        (size.width + l.width) / 2,
        l.bottom,
      ),
      l.ink,
      l.accent,
    );
    const code = 62.0, gap = 12.0;
    TextPainter line(
      String value,
      String font,
      double size,
      FontWeight weight,
    ) => TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: font,
          fontFamilyFallback: const [AppFonts.ui],
          fontWeight: weight,
          fontSize: size,
          height: 1.4,
          color: l.accent,
        ),
      ),
      textDirection: labels.direction,
      maxLines: 1,
    )..layout();
    final under = [?labels.credit, ?labels.page].join('  ·  ');
    final lines = [
      line(labels.reference, AppFonts.reading, 18, FontWeight.w700),
      line(labels.invitation, AppFonts.ui, 11.5, FontWeight.w600),
      if (under.isNotEmpty) line(under, AppFonts.ui, 10.5, FontWeight.w600),
    ];
    final widest = lines.map((p) => p.width).reduce(math.max);
    // Long sura names in English are drawn smaller rather than cut.
    final fit = math.min(1.0, (l.width - 16 - code - gap) / widest);
    final whole = code + gap + widest * fit;
    final rtl = labels.direction == TextDirection.rtl;
    final left = (size.width - whole) / 2;
    if (design case VerseCardDesign.night || VerseCardDesign.dawn) {
      _glass(
        canvas,
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(size.width / 2, l.foot),
            width: whole + 20,
            height: code + 12,
          ),
          const Radius.circular(16),
        ),
      );
    }
    AppQr.paint(
      canvas,
      Offset(rtl ? left : left + whole - code, l.foot - code / 2),
      code,
    );
    final tall = lines.fold(0.0, (sum, p) => sum + p.height);
    canvas
      ..save()
      ..translate(rtl ? left + whole : left, l.foot)
      ..scale(fit);
    var y = -tall / 2;
    for (final p in lines) {
      p.paint(canvas, Offset(rtl ? -p.width : 0, y));
      y += p.height;
      p.dispose();
    }
    canvas.restore();
  }

  // --- The designs -------------------------------------------------------------------------

  static Paint _stroke(Rect box, double width) =>
      CardArt.foil(box)..strokeWidth = width;

  /// An opening page: cream paper in an illuminated border, the sura in its cartouche.
  void _mushaf(Canvas canvas, Size size, VerseCardLayout l) {
    const paper = Color(0xFFFFFDF6), foot = Color(0xFF0C4B3B);
    final edge = size.height - _foot;
    final rtl = labels.direction == TextDirection.rtl;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = foot)
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(0, 0, size.width, edge),
          bottomLeft: const Radius.elliptical(26, 14),
          bottomRight: const Radius.elliptical(26, 14),
        ),
        Paint()..color = paper,
      );
    final left = (size.width - l.width) / 2;
    TextPainter line(String value, double size, FontWeight weight, Color ink) =>
        TextPainter(
          text: TextSpan(
            text: value,
            style: TextStyle(
              fontFamily: AppFonts.ui,
              fontWeight: weight,
              fontSize: size,
              height: 1.4,
              color: ink,
            ),
          ),
          textDirection: labels.direction,
          maxLines: 1,
        )..layout();
    if (labels.juz case final juz?) {
      final names = [
        line(juz, 11, FontWeight.w600, l.accent),
        line(labels.suraName ?? '', 11, FontWeight.w600, l.accent),
      ];
      final ends = [left, size.width - left - names[rtl ? 0 : 1].width];
      names[rtl ? 1 : 0].paint(canvas, Offset(ends[0], 18));
      names[rtl ? 0 : 1].paint(canvas, Offset(ends[1], 18));
      for (final name in names) {
        name.dispose();
      }
    } else {
      paintSuraBand(
        canvas,
        Rect.fromLTWH(left - 4, 26, l.width + 8, 44),
        labels.sura,
        labels.suraNames,
        l.ink,
      );
    }
    text.paint(
      canvas,
      page,
      Rect.fromLTWH(left, _top, l.width, text.heightOf(page)),
      l.ink,
      labels.juz == null ? l.ink : l.accent,
    );

    const code = 60.0, mark = 46.0, side = 14.0;
    final middle = edge + _foot / 2;
    AppQr.paint(
      canvas,
      Offset(rtl ? side : size.width - side - code, middle - code / 2),
      code,
    );
    final markAt = Rect.fromLTWH(
      rtl ? size.width - side - mark : side,
      middle - mark / 2,
      mark,
      mark,
    );
    AppMark.paint(canvas, markAt);
    const white = Color(0xFFFFFBF0);
    final under = [?labels.credit, ?labels.page].join('  ·  ');
    final words = [
      line(labels.published, 14, FontWeight.w700, white),
      if (under.isNotEmpty) line(under, 11, FontWeight.w600, white),
    ];
    final widest = words.map((p) => p.width).reduce(math.max);
    final fit = math.min(
      1.0,
      (size.width - 2 * side - code - mark - 24) / widest,
    );
    canvas
      ..save()
      ..translate(rtl ? markAt.left - 12 : markAt.right + 12, middle)
      ..scale(fit);
    var y = -words.fold(0.0, (sum, p) => sum + p.height) / 2;
    for (final p in words) {
      p.paint(canvas, Offset(rtl ? -p.width : 0, y));
      y += p.height;
      p.dispose();
    }
    canvas.restore();
  }

  /// Night over the city, the crescent above.
  void _night(Canvas canvas, Size size, bool story) {
    SkyPainter(
      moment: SkyMoment.byClock(DateTime.utc(2027, 2, 10, 23)),
      moon: null,
      rtl: true,
      ground: const Color(0xFF15110F),
    ).paint(canvas, Size(size.width, size.height * 1.1));
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(180, size.height * 0.4),
          size.height * 0.55,
          const [Color(0x596B4BC0), Color(0x006B4BC0)],
        ),
    );
    CardArt.stars(canvas, size, story ? 140 : 80, seed: 5);
    final moon = Offset(180, story ? 88 : 46);
    Fanous.paintGlow(
      canvas,
      moon,
      story ? 110 : 74,
      strength: 0.6,
      color: const Color(0xFFFFE3A0),
    );
    CardArt.goldMoon(canvas, moon, story ? 36 : 25);
  }

  static Path _arch(double inset, double top, double h) {
    final l = inset, r = 360 - inset, w = (r - l) / 2;
    final spring = top + w * 0.95;
    return Path()
      ..moveTo(l, h + 4)
      ..lineTo(l, spring)
      ..cubicTo(l, top + w * 0.36, 180 - w * 0.24, top + w * 0.24, 180, top)
      ..cubicTo(180 + w * 0.24, top + w * 0.24, r, top + w * 0.36, r, spring)
      ..lineTo(r, h + 4)
      ..close();
  }

  /// A niche of cut paper, light inside it.
  void _mihrab(Canvas canvas, Size size, bool story) {
    final h = size.height, box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(180, h * 0.5),
          h * 0.55,
          const [Color(0xFFFFFAEB), Color(0xFFFFEBCB), Color(0xFFF6CDA0)],
          const [0, 0.55, 1],
        ),
    );
    const papers = [Color(0xFFD98B68), Color(0xFF7A4A5C), Color(0xFF0D3440)];
    final top = story ? 40.0 : 16.0;
    final step = story ? 22.0 : 17.0;
    for (var i = 0; i < papers.length; i++) {
      final k = papers.length - 1 - i;
      final sheet = Path.combine(
        PathOperation.difference,
        Path()..addRect(box.inflate(20)),
        _arch(18.0 + k * 11, top + k * step, h),
      );
      canvas
        ..drawPath(
          sheet.shift(const Offset(0, 4)),
          Paint()
            ..color = const Color(0x66000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        )
        ..drawPath(sheet, Paint()..color = papers[i]);
    }
    final outer = _arch(18, top, h);
    canvas
      ..save()
      ..clipPath(
        Path.combine(PathOperation.difference, Path()..addRect(box), outer),
      );
    CardArt.lattice(canvas, size, 30, const Color(0x73F3CC72));
    canvas
      ..restore()
      ..drawPath(outer, _stroke(box, 2));
    // A star under the point of the arch.
    final c = Offset(180, top + 2 * step + (story ? 62 : 48));
    final foil = _stroke(box, 1.1);
    final r = story ? 17.0 : 13.0;
    canvas
      ..drawPath(CardArt.star(c, 8, r, r * 0.76, math.pi / 8), foil)
      ..drawPath(CardArt.star(c, 8, r * 0.7, r * 0.34), foil)
      ..drawLine(
        Offset(180, top + 2 * step + 8),
        Offset(180, c.dy - r - 2),
        foil,
      );
  }

  /// Emerald enamel in a border of gold stars.
  void _emerald(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    CardArt.fill(canvas, size, const [Color(0xFF0A4C3A), Color(0xFF042A20)]);
    CardArt.lattice(canvas, size, 30, const Color(0x80F3CC72));
    final field = RRect.fromRectAndRadius(
      box.deflate(32),
      const Radius.circular(22),
    );
    canvas
      ..drawRRect(
        field.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x80000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawRRect(
        field,
        Paint()
          ..shader = ui.Gradient.radial(
            size.center(Offset.zero),
            size.height * 0.55,
            const [Color(0xFF0D5E48), Color(0xFF06382B)],
          ),
      )
      ..drawRRect(field, _stroke(box, 2.2))
      ..drawRRect(field.deflate(6), _stroke(box, 0.8))
      ..drawRRect(
        RRect.fromRectAndRadius(box.deflate(7), const Radius.circular(12)),
        _stroke(box, 1.4),
      );
    // A jewel at the head and the foot.
    for (final c in [Offset(180, field.top), Offset(180, field.bottom)]) {
      final jewel = CardArt.star(c, 8, 15, 11.4, math.pi / 8);
      canvas
        ..drawPath(jewel, Paint()..color = const Color(0xFF06382B))
        ..drawPath(jewel, _stroke(box, 1.4))
        ..drawPath(
          CardArt.star(c, 8, 8.5, 4),
          Paint()..color = const Color(0xFFF3CC72),
        );
    }
  }

  /// First light over the city, the words on a sheet of glass.
  void _dawn(Canvas canvas, Size size, VerseCardLayout l) {
    SkyPainter(
      moment: SkyMoment.byClock(DateTime.utc(2027, 2, 10, 17, 40)),
      moon: null,
      rtl: false,
      ground: const Color(0xFF1C1412),
    ).paint(canvas, Size(size.width, size.height * 1.1));
    final glass = RRect.fromLTRBR(
      24,
      l.top - 18,
      size.width - 24,
      l.bottom + 18,
      const Radius.circular(30),
    );
    _glass(canvas, glass);
  }

  /// A sheet of dark glass, light on its rim.
  static void _glass(Canvas canvas, RRect glass) {
    canvas
      ..drawRRect(
        glass.shift(const Offset(0, 8)),
        Paint()
          ..color = const Color(0x4D000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      )
      ..drawRRect(
        glass,
        Paint()
          ..shader = ui.Gradient.linear(
            glass.outerRect.topLeft,
            glass.outerRect.bottomRight,
            const [Color(0xC72C2850), Color(0xCC3A2342)],
          ),
      )
      ..drawRRect(
        glass.deflate(0.7),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = ui.Gradient.linear(
            glass.outerRect.topLeft,
            glass.outerRect.bottomRight,
            const [Color(0xCCFFFFFF), Color(0x26FFFFFF), Color(0x80FFFFFF)],
            const [0, 0.5, 1],
          ),
      );
  }

  /// Fine gold lines on ivory.
  void _ivory(Canvas canvas, Size size, bool story) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = ui.Gradient.radial(
          size.center(Offset.zero),
          size.height * 0.7,
          const [Color(0xFFFFFCF3), Color(0xFFF5EBD3)],
        ),
    );
    final foil = CardArt.foil(box);
    final r = story ? 138.0 : 84.0;
    CardArt.rosette(canvas, foil, const Offset(360, 0), r);
    CardArt.rosette(canvas, foil, Offset.zero, r);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box.deflate(12), const Radius.circular(18)),
      _stroke(box, 0.9),
    );
  }

  /// Lines of light turning over the words.
  void _light(Canvas canvas, Size size, bool story) {
    CardArt.fill(canvas, size, const [
      Color(0xFF05060C),
      Color(0xFF0D0E19),
      Color(0xFF05060C),
    ]);
    final c = Offset(180, story ? 18 : -28);
    Fanous.paintGlow(
      canvas,
      c,
      320,
      strength: 0.5,
      color: const Color(0xFFE39A3A),
    );
    CardArt.stars(canvas, size, story ? 190 : 110, seed: 8);
    CardArt.lightRing(canvas, c, story ? 158 : 134);
  }
}
