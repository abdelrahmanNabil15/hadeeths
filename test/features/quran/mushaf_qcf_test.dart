import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_fonts_scope.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_line_page.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_surah_header.dart';
import 'package:mynewapp/l10n/l10n.dart';

final _lines = MushafLines.parse(
  File('assets/quran/mushaf-madinah-lines.txt').readAsStringSync(),
);
final _glyphs = MushafGlyphs.parse(
  File('assets/quran/mushaf-qcf-v2-glyphs.txt').readAsStringSync(),
  _lines,
);

/// Fonts that load when [release] is called (or fail, with [fail]); records what was asked.
class _Fonts implements MushafPageFonts {
  final loaded = <int>{};
  final asked = <int>[];
  final _waiting = <int, Completer<String>>{};
  bool suraNames = false;

  void release(int page) {
    loaded.add(page);
    _waiting.remove(page)?.complete('QCF2_P$page');
  }

  void fail(int page) =>
      _waiting.remove(page)?.completeError(Exception('offline'));

  @override
  String? loadedPageFamily(int page) =>
      loaded.contains(page) ? 'QCF2_P$page' : null;

  @override
  Future<String> loadPage(int page) {
    asked.add(page);
    if (loaded.contains(page)) return Future.value('QCF2_P$page');
    return (_waiting[page] ??= Completer<String>()).future;
  }

  @override
  String? get loadedSuraNamesFamily => suraNames ? 'QCF2_SURA_NAMES' : null;

  @override
  Future<String> loadSuraNames() async {
    suraNames = true;
    return 'QCF2_SURA_NAMES';
  }
}

Widget _host(Widget child, {MushafPageFonts? fonts, bool boldText = false}) =>
    MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MushafFontsScope(
        fonts: fonts,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(boldText: boldText),
            child: Scaffold(
              body: Center(child: FittedBox(child: child)),
            ),
          ),
        ),
      ),
    );

MushafLinePage _qcfPage(int page, {void Function(VerseRef)? onVerse}) =>
    MushafLinePage(
      lines: _lines.page(page),
      page: page,
      width: 360,
      bookmarks: const [VerseRef(10, 3)],
      onVerseActions: onVerse ?? (_) {},
      glyphs: _glyphs.page(page),
      basmalaGlyphs: _glyphs.basmala,
      qcf: QcfPageFonts(page: 'QCF2_P$page', basmala: 'QCF2_P1'),
    );

void main() {
  group('MushafLinePage in the QCF V2 page font', () {
    for (final page in [1, 2, 207, 208, 604]) {
      testWidgets('page $page keeps its exact size, without overflow', (
        tester,
      ) async {
        await tester.pumpWidget(_host(_qcfPage(page)));
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(MushafLinePage)),
          const Size(360, 360 * MushafLinePage.lineHeightFactor * 15),
        );
      });
    }

    testWidgets('draws every word and verse end as the page\'s glyphs', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_qcfPage(208)));
      var count = 0;
      for (final line in _glyphs.page(208)) {
        for (final piece in line ?? const <GlyphPiece>[]) {
          count += piece.words.length + (piece.end == null ? 0 : 1);
        }
      }
      final drawn = tester.widgetList<QcfGlyphs>(find.byType(QcfGlyphs));
      // Plus the basmala, one run of glyphs.
      expect(drawn, hasLength(count + 1));
      expect(
        drawn.where((g) => g.style.fontFamily == 'QCF2_P208'),
        hasLength(count),
      );
      // None of the Unicode text is drawn as text.
      final firstWord = _lines.page(208).whereType<VerseLine>().first;
      expect(find.text(firstWord.pieces.first.words.first), findsNothing);
    });

    testWidgets('screen readers hear the words, not the glyphs', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(_qcfPage(208)));
      final first = _lines.page(208).whereType<VerseLine>().first;
      expect(
        find.bySemanticsLabel(first.pieces.first.words.join(' ')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('Verse 1')), findsWidgets);
      handle.dispose();
    });

    testWidgets('long-pressing a glyph acts on its verse', (tester) async {
      VerseRef? pressed;
      await tester.pumpWidget(
        _host(_qcfPage(208, onVerse: (v) => pressed = v)),
      );
      final first = _glyphs.page(208).firstWhere((l) => l != null)!.first;
      await tester.longPress(
        find.byWidgetPredicate(
          (w) => w is QcfGlyphs && w.glyphs == first.words.first,
        ),
      );
      expect(pressed, first.ref);
    });

    testWidgets('the glyphs are never made bold, even with bold text on', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_qcfPage(208), boldText: true));
      final runs = tester.widgetList<RichText>(
        find.descendant(
          of: find.byType(QcfGlyphs),
          matching: find.byType(RichText),
        ),
      );
      expect(runs, isNotEmpty);
      for (final run in runs) {
        expect(run.text.style!.fontWeight, FontWeight.normal);
      }
    });
  });

  group('QcfPageFontsBuilder', () {
    Widget builder(int page, List<QcfPageFonts?> built) => QcfPageFontsBuilder(
      page: page,
      lines: _lines.page(page),
      pageCount: MushafLines.pageCount,
      builder: (context, fonts) {
        built.add(fonts);
        return const SizedBox();
      },
    );

    testWidgets('builds in the Unicode font until the page font is ready', (
      tester,
    ) async {
      final fonts = _Fonts();
      final built = <QcfPageFonts?>[];
      await tester.pumpWidget(_host(builder(208, built), fonts: fonts));
      expect(built.last, isNull);
      fonts
        ..release(208)
        ..release(1);
      await tester.pump();
      expect(built.last?.page, 'QCF2_P208');
      // Page 208 opens Yunus, so page 1's font draws its basmala.
      expect(built.last?.basmala, 'QCF2_P1');
    });

    testWidgets('a font already loaded is used at once', (tester) async {
      final fonts = _Fonts()..loaded.addAll([207]);
      final built = <QcfPageFonts?>[];
      await tester.pumpWidget(_host(builder(207, built), fonts: fonts));
      expect(built.single?.page, 'QCF2_P207');
      // No basmala on 207 (it ends at-Tawbah, and Yunus's name is its last line).
      expect(built.single?.basmala, isNull);
    });

    testWidgets('fetches the neighbouring pages too', (tester) async {
      final fonts = _Fonts();
      await tester.pumpWidget(_host(builder(300, []), fonts: fonts));
      expect(fonts.asked, containsAll([300, 299, 301]));
    });

    testWidgets('stays in the Unicode font when the font cannot be had', (
      tester,
    ) async {
      final fonts = _Fonts();
      final built = <QcfPageFonts?>[];
      await tester.pumpWidget(_host(builder(300, built), fonts: fonts));
      fonts.fail(300);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(built.last, isNull);
    });

    testWidgets('without fonts, nothing is asked for', (tester) async {
      final built = <QcfPageFonts?>[];
      await tester.pumpWidget(_host(builder(300, built)));
      expect(built.single, isNull);
    });
  });

  group('MushafSuraHeader with the sura-name font', () {
    test('maps a sura to its glyph', () {
      expect(MushafSuraHeader.nameGlyph(1), '');
      expect(MushafSuraHeader.nameGlyph(10), '');
      expect(MushafSuraHeader.nameGlyph(114), '');
    });

    testWidgets('draws the calligraphic name once the font is loaded', (
      tester,
    ) async {
      final fonts = _Fonts();
      await tester.pumpWidget(
        _host(
          const SizedBox(width: 360, child: MushafSuraHeader(sura: 10)),
          fonts: fonts,
        ),
      );
      await tester.pump();
      final name = tester.widget<QcfGlyphs>(find.byType(QcfGlyphs));
      expect(name.glyphs, '');
      expect(name.style.fontFamily, 'QCF2_SURA_NAMES');
      expect(find.text('سورة يونس'), findsNothing);
    });
  });
}
