import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/glass_panel.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/still_paint.dart';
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
  /// How much of the width one card takes; its neighbours look in from the sides.
  static const _page = 0.72;

  late GreetingChoice _choice = widget.store.load();
  late final _pages = PageController(
    viewportFraction: _page,
    initialPage: _choice.design.index,
  );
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
    _pages.dispose();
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

  void _step(int by) {
    final to = _choice.design.index + by;
    if (to < 0 || to >= GreetingDesign.values.length) return;
    if (context.reduceMotion) return _pages.jumpToPage(to);
    _pages.animateToPage(
      to,
      duration: AppMotion.page,
      curve: AppMotion.standard,
    );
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
    final (top, foot) = GreetingCardPainter.mood(_choice.design);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: top,
        body: AnimatedContainer(
          duration: context.motion(AppMotion.emphasis),
          curve: AppMotion.standard,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(top, Colors.black, 0.25)!,
                Color.lerp(foot, top, 0.25)!,
                Color.lerp(foot, Colors.black, 0.45)!,
              ],
              stops: const [0, 0.6, 1],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopBar(title: l10n.greetingTitle),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.lg,
                      ).withBottomInset(context),
                      children: [
                        SizedBox(
                          height: math.max(260, constraints.maxHeight * 0.63),
                          child: _carousel(l10n, text),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ContentWidth(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                            ),
                            child: GlassPanel(child: _controls(l10n, text)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _carousel(AppLocalizations l10n, GreetingText text) {
    final format = _choice.format;
    return Semantics(
      container: true,
      label: l10n.greetingDesignLabel(
        greetingDesignName(l10n, _choice.design),
        text.title,
      ),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      value: '${_choice.design.index + 1}',
      increasedValue: '${_choice.design.index + 2}',
      decreasedValue: '${_choice.design.index}',
      excludeSemantics: true,
      child: PageView.builder(
        controller: _pages,
        itemCount: GreetingDesign.values.length,
        onPageChanged: (i) => _show(GreetingDesign.values[i]),
        itemBuilder: (context, i) => AnimatedBuilder(
          animation: _pages,
          builder: (context, card) {
            final at = _pages.position.hasContentDimensions
                ? _pages.page ?? i.toDouble()
                : _choice.design.index.toDouble();
            final rtl = Directionality.of(context) == TextDirection.rtl;
            final off = (i - at).clamp(-1.0, 1.0) * (rtl ? -1 : 1);
            if (context.reduceMotion) return card!;
            // The cards stand in a gentle curve, the one in the middle nearest.
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0011)
                ..rotateY(-off * 0.42)
                ..scaleByDouble(1 - off.abs() * 0.1, 1 - off.abs() * 0.1, 1, 1),
              child: card,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Center(
              child: GestureDetector(
                onTap: () => _step(i - _choice.design.index),
                child: AspectRatio(
                  aspectRatio: format.width / format.height,
                  child: GreetingPreview(
                    design: GreetingDesign.values[i],
                    text: text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
    final share = _ShareButton(
      label: l10n.greetingShare,
      busy: _busy,
      onTap: () => _share(text),
    );
    final format = GlassSegments<GreetingFormat>(
      selected: _choice.format,
      haptics: widget.haptics,
      onSelected: (format) =>
          setState(() => _choice = _choice.copyWith(format: format)),
      options: [
        (GreetingFormat.story, l10n.greetingStory, ''),
        (GreetingFormat.post, l10n.greetingPost, ''),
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
                  child: _WordsPill(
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: const Color(0x73000000),
          blurRadius: radius,
          offset: Offset(0, radius * 0.45),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: RepaintBoundary(
        child: StillPaint(
          painter: GreetingCardPainter(design: design, text: text),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: AppSizes.minTouchTarget,
          child: GlassPanel(
            radius: AppSizes.minTouchTarget / 2,
            padding: EdgeInsets.zero,
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              padding: EdgeInsets.zero,
              color: SkyGlass.ink,
              icon: const AppIcon(Icons.close, color: SkyGlass.ink),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w800,
                color: SkyGlass.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.minTouchTarget),
      ],
    ),
  );
}

class _WordsPill extends StatelessWidget {
  const _WordsPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.medium),
        curve: AppMotion.standard,
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? SkyGlass.ink : const Color(0x3D000000),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.ui,
            fontSize: AppTextSize.meta,
            fontWeight: FontWeight.w700,
            color: selected ? SkyGlass.onInk : SkyGlass.ink,
          ),
        ),
      ),
    ),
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

class _ShareButton extends StatelessWidget {
  const _ShareButton({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressableScale(
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: SkyGlass.ink,
        foregroundColor: SkyGlass.onInk,
        disabledBackgroundColor: SkyGlass.ink.withValues(alpha: 0.6),
        disabledForegroundColor: SkyGlass.onInk,
        minimumSize: const Size(0, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: busy ? null : onTap,
      icon: const AppIcon(Icons.share, color: SkyGlass.onInk),
      label: Text(label),
    ),
  );
}
