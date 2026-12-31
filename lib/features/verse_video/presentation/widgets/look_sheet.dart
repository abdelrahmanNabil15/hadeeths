import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The finer choices of a film, on glass over the studio so that each is seen as it is made.
Future<void> showLookSheet(
  BuildContext context, {
  required VideoLook look,
  required bool fonts,
  required ValueChanged<VideoLook> onChanged,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x33000000),
  elevation: 0,
  builder: (_) => _LookSheet(look: look, fonts: fonts, onChanged: onChanged),
);

class _LookSheet extends StatefulWidget {
  const _LookSheet({
    required this.look,
    required this.fonts,
    required this.onChanged,
  });

  final VideoLook look;
  final bool fonts;
  final ValueChanged<VideoLook> onChanged;

  @override
  State<_LookSheet> createState() => _LookSheetState();
}

class _LookSheetState extends State<_LookSheet> {
  late VideoLook _look = widget.look;

  void _set(VideoLook look) {
    setState(() => _look = look);
    widget.onChanged(look);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_look.hasFrames)
                _Choice<VideoFrame>(
                  title: l10n.verseVideoFrame,
                  selected: _look.frame,
                  onSelected: (frame) => _set(_look.copyWith(frame: frame)),
                  options: [
                    (VideoFrame.full, l10n.verseVideoFrameFull),
                    (VideoFrame.band, l10n.verseVideoFrameBand),
                  ],
                ),
              if (_look.isPhoto)
                _Choice<VideoInk>(
                  title: l10n.verseVideoInk,
                  selected: _look.ink,
                  onSelected: (ink) => _set(_look.copyWith(ink: ink)),
                  options: [
                    (VideoInk.white, l10n.verseVideoInkWhite),
                    (VideoInk.gold, l10n.verseVideoInkGold),
                  ],
                ),
              if (widget.fonts)
                _Choice<VideoFont>(
                  title: l10n.verseVideoFont,
                  selected: _look.font,
                  onSelected: (font) => _set(_look.copyWith(font: font)),
                  options: [
                    (VideoFont.mushaf, l10n.verseVideoFontMushaf),
                    (VideoFont.amiri, l10n.verseVideoFontAmiri),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppFonts.ui,
              fontSize: AppTextSize.meta,
              fontWeight: FontWeight.w700,
              color: SkyGlass.ink,
            ),
          ),
        ),
        GlassSegments<T>(
          options: [for (final (value, name) in options) (value, name, '')],
          selected: selected,
          onSelected: onSelected,
        ),
      ],
    ),
  );
}
