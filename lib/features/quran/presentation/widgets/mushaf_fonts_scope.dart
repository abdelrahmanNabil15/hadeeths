import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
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

/// Starts loading the fonts the reader is most likely to need first, so its first page opens in the
/// printed script rather than the bundled one: the sura-name font and page 1's font (whose glyphs
/// draw the basmala of every sura but one), and, with [page], that page and the ones beside it.
/// Fire and forget: a font that cannot be had now (offline) is simply asked for again later.
void warmMushafFonts(
  MushafPageFonts fonts, {
  int? page,
  int pageCount = MushafLines.pageCount,
}) {
  fonts.loadSuraNames().ignore();
  for (final p in [
    1,
    if (page != null) ...[page, page + 1, page - 1],
  ]) {
    if (p >= 1 && p <= pageCount) fonts.loadPage(p).ignore();
  }
}

/// Loads the QCF V2 fonts [lines] need (the page's own font, and page 1's for a basmala) and builds
/// the page with them once they are ready.
///
/// A font already kept on the phone is ready in a moment, so the page's text is held back for up to
/// [fallbackAfter] rather than drawn first in the bundled Unicode font and then swapped (which read
/// as two different scripts, sizes and weights on one screen). Only a font that takes longer (a
/// first download, or offline) gives way to the bundled font, so the reader never waits on the
/// network. The neighbouring pages' fonts are fetched too, so turning the page is usually instant.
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

  /// How long the page's text is held back for its fonts before it is set in the bundled font.
  static const fallbackAfter = mushafFontPatience;

  /// How many pages either side have their fonts fetched ahead.
  static const lookAhead = 2;

  @override
  State<QcfPageFontsBuilder> createState() => _QcfPageFontsBuilderState();
}

class _QcfPageFontsBuilderState extends State<QcfPageFontsBuilder> {
  MushafPageFonts? _fonts;
  String? _page;
  String? _basmala;

  /// True once the fonts have had [QcfPageFontsBuilder.fallbackAfter] (or failed): the bundled
  /// font may be shown.
  bool _gaveUp = false;
  Timer? _wait;

  bool get _needsBasmala => widget.lines.any((l) => l is BasmalaLine);

  bool get _ready => _page != null && (!_needsBasmala || _basmala != null);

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

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _giveUp() {
    _wait?.cancel();
    if (mounted && !_gaveUp) setState(() => _gaveUp = true);
  }

  void _arrived() {
    if (_ready) _wait?.cancel();
  }

  void _request() {
    final fonts = _fonts;
    _page = fonts?.loadedPageFamily(widget.page);
    _basmala = _needsBasmala ? fonts?.loadedPageFamily(1) : null;
    _wait?.cancel();
    _gaveUp = fonts == null || _ready;
    if (fonts == null) return;
    if (!_gaveUp) {
      _wait = Timer(QcfPageFontsBuilder.fallbackAfter, _giveUp);
    }
    final page = widget.page;
    if (_page == null) {
      fonts
          .loadPage(page)
          .then(
            (family) {
              if (mounted && widget.page == page) {
                setState(() => _page = family);
                _arrived();
              }
            },
            onError: (Object _) {
              if (widget.page == page) _giveUp();
            },
          );
    }
    if (_needsBasmala && _basmala == null) {
      fonts
          .loadPage(1)
          .then(
            (family) {
              if (mounted && widget.page == page) {
                setState(() => _basmala = family);
                _arrived();
              }
            },
            onError: (Object _) {
              if (widget.page == page) _giveUp();
            },
          );
    }
    for (var step = 1; step <= QcfPageFontsBuilder.lookAhead; step++) {
      for (final next in [page + step, page - step]) {
        if (next >= 1 && next <= widget.pageCount) {
          fonts.loadPage(next).ignore();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    // Held back (but laid out, so nothing moves) until the printed script is ready, then faded in.
    return AnimatedOpacity(
      opacity: _ready || _gaveUp ? 1 : 0,
      duration: context.motion(AppMotion.short),
      child: widget.builder(
        context,
        page == null ? null : QcfPageFonts(page: page, basmala: _basmala),
      ),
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
