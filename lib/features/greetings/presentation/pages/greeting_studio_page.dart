import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/card_studio.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:mynewapp/features/greetings/presentation/greeting_labels.dart';
import 'package:mynewapp/features/greetings/presentation/widgets/greeting_card.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Makes a greeting card: swipe between the pictures, pick the greeting, write the names, and
/// share it as an image. The page takes the colours of the card in the middle, and its controls
/// lie on glass over them. Nothing leaves the phone except through the system's share sheet.
class GreetingStudioPage extends StatefulWidget {
  const GreetingStudioPage({
    super.key,
    required this.store,
    required this.sharer,
    this.isEid,
    this.haptics = const SystemHaptics(),
  });

  final GreetingStore store;
  final ImageSharer sharer;

  /// Whether Eid greetings come first today.
  final Future<bool> Function()? isEid;
  final Haptics haptics;

  @override
  State<GreetingStudioPage> createState() => _GreetingStudioPageState();
}

class _GreetingStudioPageState extends State<GreetingStudioPage> {
  late GreetingChoice _choice = widget.store.load();
  late final _from = TextEditingController(text: _choice.from);
  final _to = TextEditingController();
  bool _eid = false;
  GreetingWords? _picked;
  bool _busy = false;

  GreetingWords get _words =>
      _picked ??
      (_eid ? GreetingWords.eidMubarak : GreetingWords.ramadanKareem);

  @override
  void initState() {
    super.initState();
    _to.addListener(_typed);
    _from.addListener(_typed);
    unawaited(_askSeason());
  }

  Future<void> _askSeason() async {
    try {
      final eid = await widget.isEid?.call() ?? false;
      if (mounted && eid) setState(() => _eid = true);
    } on Object {
      // Ramadan's greetings stay first.
    }
  }

  void _typed() =>
      setState(() => _choice = _choice.copyWith(from: _from.text.trim()));

  @override
  void dispose() {
    unawaited(_save());
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await widget.store.save(_choice);
    } on Object {
      // Only a convenience for the next card.
    }
  }

  void _show(GreetingDesign design) {
    widget.haptics.selection();
    setState(() => _choice = _choice.copyWith(design: design));
  }

  Future<void> _share(GreetingText text) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.shareCardFailed;
    unawaited(_save());
    try {
      final png = await greetingPng(_choice.design, _choice.format, text);
      await widget.sharer.sharePngs([png], text: text.title);
    } on Object {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = greetingText(context, _words, to: _to.text, from: _from.text);
    return CardStudio(
      title: l10n.greetingTitle,
      mood: GreetingCardPainter.mood(_choice.design),
      carousel: CardCarousel(
        count: GreetingDesign.values.length,
        initial: _choice.design.index,
        aspectRatio: (_) => _choice.format.width / _choice.format.height,
        label: l10n.greetingDesignLabel(
          greetingDesignName(l10n, _choice.design),
          text.title,
        ),
        onChanged: (i) => _show(GreetingDesign.values[i]),
        itemBuilder: (context, i) =>
            GreetingPreview(design: GreetingDesign.values[i], text: text),
      ),
      controls: _controls(l10n, text),
    );
  }

  Widget _controls(AppLocalizations l10n, GreetingText text) {
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final to = _NameField(
      controller: _to,
      label: l10n.greetingToHint,
      next: true,
    );
    final from = _NameField(controller: _from, label: l10n.greetingFromHint);
    final share = GlassShareButton(
      label: l10n.greetingShare,
      busy: _busy,
      onTap: () => _share(text),
    );
    final format = GlassSegments<CardFormat>(
      selected: _choice.format,
      haptics: widget.haptics,
      onSelected: (format) =>
          setState(() => _choice = _choice.copyWith(format: format)),
      options: [
        (CardFormat.story, l10n.greetingStory, ''),
        (CardFormat.post, l10n.greetingPost, ''),
      ],
    );
    const gap = SizedBox.square(dimension: AppSpacing.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final words in GreetingWords.ordered(eid: _eid))
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: GlassPill(
                    label: greetingTitle(l10n, words),
                    selected: words == _words,
                    onTap: () {
                      widget.haptics.selection();
                      setState(() => _picked = words);
                    },
                  ),
                ),
            ],
          ),
        ),
        gap,
        if (stacked) ...[
          to,
          gap,
          from,
          gap,
          format,
          gap,
          share,
        ] else ...[
          Row(
            children: [
              Expanded(child: to),
              gap,
              Expanded(child: from),
            ],
          ),
          gap,
          Row(
            children: [
              Expanded(child: format),
              gap,
              Expanded(child: share),
            ],
          ),
        ],
      ],
    );
  }
}

/// A card on the page, with its rounded corners and shadow; the shared image has neither.
class GreetingPreview extends StatelessWidget {
  const GreetingPreview({
    super.key,
    required this.design,
    required this.text,
    this.radius = 22,
  });

  final GreetingDesign design;
  final GreetingText text;
  final double radius;

  @override
  Widget build(BuildContext context) => CardFrame(
    radius: radius,
    painter: GreetingCardPainter(design: design, text: text),
  );
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.label,
    this.next = false,
  });

  final TextEditingController controller;
  final String label;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      maxLength: GreetingChoice.longestName,
      textInputAction: next ? TextInputAction.next : TextInputAction.done,
      textCapitalization: TextCapitalization.words,
      cursorColor: SkyGlass.ink,
      style: const TextStyle(
        fontFamily: AppFonts.ui,
        fontSize: AppTextSize.meta,
        fontWeight: FontWeight.w600,
        color: SkyGlass.ink,
      ),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(color: Color(0xCCFFFBF2)),
        counterText: '',
        filled: true,
        fillColor: const Color(0x3D000000),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: SkyGlass.ink, width: 1.5),
        ),
      ),
    );
  }
}
