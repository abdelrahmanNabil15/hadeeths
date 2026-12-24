import 'package:flutter/material.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/core/design_system/cloth_colors.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_card.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/app_icons.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/geometric_pattern.dart';
import 'package:mynewapp/core/widgets/pressable_scale.dart';
import 'package:mynewapp/core/widgets/section_heading.dart';
import 'package:mynewapp/core/widgets/settings_list.dart';
import 'package:mynewapp/core/widgets/tool_glyph.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/pages/adhkar_page.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';
import 'package:mynewapp/features/app_review/presentation/review_scope.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/favorites/presentation/favorites_page.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/settings/presentation/pages/about_page.dart';
import 'package:mynewapp/features/settings/presentation/pages/settings_page.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/features/tracker/presentation/pages/tracker_page.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Secondary destinations, in two groups: the personal tools as large tiles (the adhkar first,
/// on the emerald card, as the one used every day), then the app's own pages as a
/// settings-style list.
class MorePage extends StatelessWidget {
  const MorePage({
    super.key,
    this.tracker,
    this.adhkar,
    this.adhkarProgress,
    this.tasbeeh,
    this.favorites,
    this.onDeleteAll,
    this.ramadanHubPage,
    this.ramadanLights = false,
  });

  /// Builds the Ramadan preparation hub; null when it is not offered.
  final WidgetBuilder? ramadanHubPage;

  /// Whether this build decorates Home around Ramadan.
  final bool ramadanLights;

  /// Deletes everything the app keeps about the user (offered in Settings).
  final Future<bool> Function()? onDeleteAll;

  /// Favourite hadiths; null when they are not available.
  final FavoritesRepository? favorites;

  /// The bundled adhkar; null when they are not available.
  final AdhkarRepository? adhkar;

  /// The adhkar progress the app shares; the adhkar page keeps its own when null.
  final AdhkarCubit? adhkarProgress;

  /// The counter's storage; null when it is not available.
  final TasbeehRepository? tasbeeh;

  /// What the prayer tracker needs; null when it is not available.
  final ({PrayerLogRepository log, PrayerServices services})? tracker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void open(Widget page) =>
        Navigator.of(context).push(appRoute<void>(builder: (_) => page));
    final tools = [
      if (adhkar != null)
        _Tool(
          glyph: ToolGlyph.adhkar,
          title: l10n.adhkarTitle,
          blurb: l10n.moreAdhkarBlurb,
          onTap: () =>
              open(AdhkarPage(repository: adhkar!, cubit: adhkarProgress)),
        ),
      if (tasbeeh != null)
        _Tool(
          glyph: ToolGlyph.subha,
          title: l10n.tasbeehTitle,
          blurb: l10n.moreTasbeehBlurb,
          onTap: () => open(TasbeehPage(repository: tasbeeh!)),
        ),
      if (tracker != null)
        _Tool(
          glyph: ToolGlyph.tracker,
          title: l10n.trackerTitle,
          blurb: l10n.moreTrackerBlurb,
          onTap: () =>
              open(TrackerPage(log: tracker!.log, services: tracker!.services)),
        ),
      if (favorites != null)
        _Tool(
          glyph: ToolGlyph.favorites,
          title: l10n.favoritesTitle,
          blurb: l10n.moreFavoritesBlurb,
          onTap: () => open(FavoritesPage(repository: favorites!)),
        ),
    ];
    final review = ReviewScope.maybeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMore)),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg).withBottomInset(context),
          children: [
            if (tools.isNotEmpty) ...[
              SectionHeading(l10n.moreToolsHeading),
              const SizedBox(height: AppSpacing.sm),
              _ToolGrid(tools: tools),
              const SizedBox(height: AppSpacing.xl),
            ],
            SettingsSection(
              title: l10n.moreAppHeading,
              children: [
                if (ramadanHubPage != null)
                  SettingsRow(
                    icon: Icons.nightlight_outlined,
                    title: l10n.ramadanPrepTitle,
                    onTap: () => open(Builder(builder: ramadanHubPage!)),
                  ),
                SettingsRow(
                  icon: AppIcons.settings,
                  title: l10n.settings,
                  onTap: () => open(
                    SettingsPage(
                      onDeleteAll: onDeleteAll,
                      ramadanLights: ramadanLights,
                    ),
                  ),
                ),
                SettingsRow(
                  icon: AppIcons.info,
                  tint: SettingsTint.slate,
                  title: l10n.aboutTitle,
                  onTap: () => open(const AboutPage(extended: true)),
                ),
                // Opens the store page; shown only where there is one to open.
                if (review != null && review.manualAvailable)
                  SettingsRow(
                    icon: Icons.star_outline_rounded,
                    tint: SettingsTint.gold,
                    title: l10n.rateApp,
                    onTap: review.rateNow,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tool {
  const _Tool({
    required this.glyph,
    required this.title,
    required this.blurb,
    required this.onTap,
  });

  final ToolGlyph glyph;
  final String title;
  final String blurb;
  final VoidCallback onTap;
}

/// The first tool on the emerald card across the full width, the rest two to a row; one to a row
/// when two would not fit (a narrow phone or large text).
class _ToolGrid extends StatelessWidget {
  const _ToolGrid({required this.tools});

  final List<_Tool> tools;

  /// The narrowest a half-width tile may be at 100% text.
  static const double _minTileWidth = 150;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final pairs =
            constraints.maxWidth >= 2 * _minTileWidth * scale + AppSpacing.md;
        final rest = tools.skip(1).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ToolTile(tool: tools.first, featured: true),
            if (!pairs)
              for (final tool in rest) ...[
                const SizedBox(height: AppSpacing.md),
                _ToolTile(tool: tool),
              ]
            else
              for (var i = 0; i < rest.length; i += 2) ...[
                const SizedBox(height: AppSpacing.md),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _ToolTile(tool: rest[i])),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: i + 1 < rest.length
                            ? _ToolTile(tool: rest[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        );
      },
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool, this.featured = false});

  final _Tool tool;

  /// On the emerald card, with the icon beside the words rather than above them.
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final title = Text(
      tool.title,
      style: TextStyle(
        fontSize: AppTextSize.body + 1,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: featured ? colors.onHero : scheme.onSurface,
      ),
    );
    final blurb = Text(
      tool.blurb,
      style: TextStyle(
        fontSize: AppTextSize.meta,
        height: AppLineHeight.body,
        color: featured ? colors.onHeroMuted : scheme.onSurfaceVariant,
      ),
    );
    final Widget content;
    if (featured) {
      content = Stack(
        children: [
          Positioned.fill(
            child: GeometricPattern(
              color: colors.heroAccent.withValues(alpha: 0.08),
              tileSize: 44,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ClothColors.of(context).cream,
                      border: Border.all(color: ClothColors.of(context).ochre),
                    ),
                    alignment: Alignment.center,
                    child: ArtIcon(tool.glyph.art, size: 34),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: AppSpacing.xs),
                      blurb,
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: AppIcon(AppIcons.chevron, color: colors.onHeroMuted),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsIcon.glyph(tool.glyph),
            const SizedBox(height: AppSpacing.md),
            title,
            const SizedBox(height: AppSpacing.xs),
            blurb,
          ],
        ),
      );
    }
    // One node for a screen reader: "Tasbeeh counter, Count, with or without a target, button".
    return PressableScale(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: AppCard(
            color: featured ? colors.hero : null,
            borderColor: featured ? colors.hero : null,
            onTap: tool.onTap,
            child: content,
          ),
        ),
      ),
    );
  }
}
