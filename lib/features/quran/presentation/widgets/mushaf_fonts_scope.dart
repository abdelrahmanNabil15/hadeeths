import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/quran/domain/mushaf_glyphs.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';

/// Makes the QCF V2 fonts (see [MushafPageFonts]) available to the reader below it. Without one
/// (tests, or a build that does not offer the fonts), everything is set in the bundled fonts.
class MushafFontsScope extends InheritedWidget {
  const MushafFontsScope({
    super.key,
    required this.fonts,
    required super.child,
  });

  final MushafPageFonts? fonts;

  static MushafPageFonts? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MushafFontsScope>()?.fonts;

  @override
  bool updateShouldNotify(MushafFontsScope oldWidget) =>
      fonts != oldWidget.fonts;
}

/// The QCF V2 fonts one page is drawn in, once they are loaded.
class QcfPageFonts {
  const QcfPageFonts({required this.page, this.basmala});

  /// The family of the page's own font.
  final String page;

  /// The family of page 1's font, whose glyphs of al-Fatihah's first verse draw the basmala that
  /// opens the other suras; null when the page has no basmala or that font is not loaded yet.
  final String? basmala;
}

/// Loads the QCF V2 fonts [lines] need (the page's own font, and page 1's for a basmala) and builds
/// the page with them once they are ready. Until then, or when they cannot be had (offline, a
/// changed file), it builds the page with null, which sets it in the bundled Unicode font: the
/// reader never waits on a download. The neighbouring pages' fonts are fetched too, so turning
/// the page is usually instant.
class QcfPageFontsBuilder extends StatefulWidget {
  const QcfPageFontsBuilder({
    super.key,
    required this.page,
    required this.lines,
    required this.pageCount,
    required this.builder,
  });

  final int page;
  final List<MushafLine> lines;
  final int pageCount;
  final Widget Function(BuildContext context, QcfPageFonts? fonts) builder;

  @override
  State<QcfPageFontsBuilder> createState() => _QcfPageFontsBuilderState();
}

class _QcfPageFontsBuilderState extends State<QcfPageFontsBuilder> {
  MushafPageFonts? _fonts;
  String? _page;
  String? _basmala;

  bool get _needsBasmala => widget.lines.any((l) => l is BasmalaLine);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fonts = MushafFontsScope.maybeOf(context);
    if (fonts != _fonts) {
      _fonts = fonts;
      _request();
    }
  }

  @override
  void didUpdateWidget(QcfPageFontsBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) _request();
  }

  void _request() {
    final fonts = _fonts;
    _page = fonts?.loadedPageFamily(widget.page);
    _basmala = _needsBasmala ? fonts?.loadedPageFamily(1) : null;
    if (fonts == null) return;
    final page = widget.page;
    if (_page == null) {
      fonts.loadPage(page).then((family) {
        if (mounted && widget.page == page) setState(() => _page = family);
      }, onError: (Object _) {});
    }
    if (_needsBasmala && _basmala == null) {
      fonts.loadPage(1).then((family) {
        if (mounted && widget.page == page) {
          setState(() => _basmala = family);
        }
      }, onError: (Object _) {});
    }
    for (final next in [page + 1, page - 1]) {
      if (next >= 1 && next <= widget.pageCount) {
        fonts.loadPage(next).ignore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    return widget.builder(
      context,
      page == null ? null : QcfPageFonts(page: page, basmala: _basmala),
    );
  }
}

/// Glyphs of a QCF font, drawn exactly in [style]. A [RichText], not a [Text]: the glyphs must
/// never be made bold (by the ambient text style or the system's bold-text setting), because a
/// synthesised bold strokes the calligraphy's overlapping outlines and leaves them hollow.
class QcfGlyphs extends StatelessWidget {
  const QcfGlyphs(this.glyphs, {super.key, required this.style});

  final String glyphs;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      text: glyphs,
      style: style.copyWith(
        fontWeight: FontWeight.normal,
        fontStyle: FontStyle.normal,
        decoration: TextDecoration.none,
      ),
    ),
    textDirection: TextDirection.rtl,
    maxLines: 1,
    softWrap: false,
    textScaler: TextScaler.noScaling,
  );
}
