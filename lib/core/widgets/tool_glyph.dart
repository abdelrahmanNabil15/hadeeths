import 'package:mynewapp/core/widgets/art_icon.dart';

/// The app's tools, each with its own drawing, so the same tool looks the same wherever it is
/// offered (Home, More).
enum ToolGlyph {
  subha(ArtGlyph.subha),
  qibla(ArtGlyph.qibla),
  adhkar(ArtGlyph.adhkar),
  tracker(ArtGlyph.tracker),
  favorites(ArtGlyph.favorites);

  const ToolGlyph(this.art);

  /// The same tool in cloth colours, for tiles and cards.
  final ArtGlyph art;
}
