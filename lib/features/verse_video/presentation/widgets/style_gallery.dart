import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/video_labels.dart';
import 'package:mynewapp/features/verse_video/presentation/widgets/film_stage.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Every style, a shelf at a time, as small pictures of the user's own verse. Answers the one tapped.
Future<VideoStyle?> showStyleGallery(
  BuildContext context, {
  required VideoStyle selected,
  List<VideoFamily> families = VideoFamily.values,
  required Future<bool> Function(VideoStyle style) load,
  required FilmPoster Function(VideoStyle style) posterOf,
}) => showModalBottomSheet<VideoStyle>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x66000000),
  elevation: 0,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.8,
    maxChildSize: 0.92,
    builder: (_, scroll) => _Gallery(
      scroll: scroll,
      selected: selected,
      families: families,
      load: load,
      posterOf: posterOf,
    ),
  ),
);

class _Gallery extends StatefulWidget {
  const _Gallery({
    required this.scroll,
    required this.selected,
    required this.families,
    required this.load,
    required this.posterOf,
  });

  final ScrollController scroll;
  final VideoStyle selected;
  final List<VideoFamily> families;
  final Future<bool> Function(VideoStyle style) load;
  final FilmPoster Function(VideoStyle style) posterOf;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late var _family = widget.selected.family;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final styles = VideoStyle.of(_family);
    // The name under each picture grows with the text.
    final name = MediaQuery.textScalerOf(context).scale(AppTextSize.meta) * 1.6;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: GlassPanel(
        padding: EdgeInsets.zero,
        // Solid instead: a blur this large, worked out for every frame, halved the speed of
        // scrolling on a mid-range phone.
        blur: false,
        color: SkyGlass.solid,
        child: CustomScrollView(
          controller: widget.scroll,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: GlassSegments<VideoFamily>(
                  selected: _family,
                  onSelected: (family) => setState(() => _family = family),
                  options: [
                    for (final family in widget.families)
                      (family, l10n.videoFamily(family), ''),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  const gap = AppSpacing.md;
                  final columns = (constraints.crossAxisExtent / 118)
                      .ceil()
                      .clamp(3, 6);
                  final wide =
                      (constraints.crossAxisExtent - gap * (columns - 1)) /
                      columns;
                  return SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: wide * 16 / 9 + AppSpacing.xs + name,
                    ),
                    itemCount: styles.length,
                    itemBuilder: (context, i) => _Tile(
                      key: ValueKey(styles[i]),
                      style: styles[i],
                      selected: styles[i] == widget.selected,
                      load: widget.load,
                      posterOf: widget.posterOf,
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({
    super.key,
    required this.style,
    required this.selected,
    required this.load,
    required this.posterOf,
  });

  final VideoStyle style;
  final bool selected;
  final Future<bool> Function(VideoStyle style) load;
  final FilmPoster Function(VideoStyle style) posterOf;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  /// Null until its photograph is read: there is nothing to draw yet.
  FilmPoster? _poster;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    await widget.load(widget.style);
    if (mounted) setState(() => _poster = widget.posterOf(widget.style));
  }

  @override
  Widget build(BuildContext context) {
    final name = context.l10n.videoStyle(widget.style);
    const corner = BorderRadius.all(Radius.circular(14));
    return Semantics(
      button: true,
      selected: widget.selected,
      label: name,
      excludeSemantics: true,
      onTap: () => Navigator.of(context).pop(widget.style),
      child: GestureDetector(
        onTap: () => Navigator.of(context).pop(widget.style),
        child: Column(
          children: [
            Expanded(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: corner,
                  border: widget.selected
                      ? Border.all(color: SkyGlass.ink, width: 2.5)
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: corner,
                  child: ColoredBox(
                    color: const Color(0x3D000000),
                    child: switch (_poster) {
                      final poster? => RepaintBoundary(
                        child: StillPaint(
                          painter: poster,
                          child: const SizedBox.expand(),
                        ),
                      ),
                      null => const SizedBox.expand(),
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.meta,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: SkyGlass.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
