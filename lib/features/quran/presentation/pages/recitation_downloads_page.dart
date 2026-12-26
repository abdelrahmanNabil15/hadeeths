import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/scroll_insets.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/format/digits.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/app_icon.dart';
import 'package:mynewapp/core/widgets/content_width.dart';
import 'package:mynewapp/core/widgets/switch_row.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/recitation_sizes.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/quran_labels.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_content_cubit.dart';
import 'package:mynewapp/features/quran/presentation/state/recitation_downloads_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/glass_top_bar.dart';
import 'package:mynewapp/features/quran/presentation/widgets/reciter_art.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// [bytes] in words: "1.7 GB", "38 MB".
String fileSize(BuildContext context, int bytes) {
  final l10n = context.l10n;
  final digits = context.digits;
  // Arabic numerals take their own decimal mark.
  String number(String latin) => digits.localize(
    digits.localize('0') == '0' ? latin : latin.replaceAll('.', '٫'),
  );
  if (bytes >= 1000000000) {
    return l10n.sizeGigabytes(number((bytes / 1000000000).toStringAsFixed(1)));
  }
  final megabytes = bytes / 1000000;
  return l10n.sizeMegabytes(
    number(
      bytes > 0 && megabytes < 10
          ? megabytes.toStringAsFixed(1)
          : megabytes.round().toString(),
    ),
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// The page's ground: the colour of the reciter falling into the app's own.
class _Ground extends StatelessWidget {
  const _Ground({
    required this.title,
    required this.look,
    required this.slivers,
  });

  final String title;
  final ReciterLook? look;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.brightness == Brightness.light;
    final look = this.look;
    final glow = look == null
        ? scheme.surface
        : Color.lerp(scheme.surface, look.light, light ? 0.2 : 0.3)!;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [glow, scheme.surface],
            stops: const [0.1, 0.75],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ContentWidth(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        MediaQuery.paddingOf(context).top +
                            GlassTopBar.height +
                            AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ).withBottomInset(context),
                      sliver: SliverMainAxisGroup(slivers: slivers),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: GlassTopBar(title: title, color: glow),
            ),
          ],
        ),
      ),
    );
  }
}

/// One reciter's recitation: all of it with a tap, or the suras one by one.
class ReciterDownloadsPage extends StatelessWidget {
  const ReciterDownloadsPage({
    super.key,
    required this.reciter,
    required this.look,
  });

  final Reciter reciter;
  final ReciterLook look;

  /// With more suras missing than this, the ones there are counted instead.
  static const _namedAtMost = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final downloads = context.read<RecitationDownloadsCubit?>()!;
    final (first, second) = reciterNames(context, reciter.name);
    final without = SuraRecitations.missing(reciter.id);
    final missing = [for (final sura in without) suraName(context, sura)];
    final suras = [
      for (var sura = 1; sura <= RecitationSizes.suras; sura++)
        if (!without.contains(sura)) sura,
    ];
    return BlocBuilder<RecitationDownloadsCubit, RecitationDownloadsState>(
      bloc: downloads,
      builder: (context, state) {
        final kept = state.of(reciter.id);
        return _Ground(
          title: l10n.quranDownloads,
          look: look,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ReciterRosette(
                      name: reciter.name,
                      look: look,
                      size: 116,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    first,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.editorial,
                      fontSize: 28,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    [?second, recitationWay(context, reciter)].join(' · '),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: AppTextSize.meta,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _Mushaf(
                    reciter: reciter,
                    look: look,
                    state: state,
                    downloads: downloads,
                  ),
                  if (missing.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      missing.length > _namedAtMost
                          ? l10n.quranReciterOnly(
                              suraCount(context, suras.length),
                            )
                          : l10n.quranReciterMissing(
                              missing.join(
                                context.apiLanguage == 'ar' ? '، ' : ', ',
                              ),
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: AppTextSize.meta,
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.quranDownloadSuras,
                      style: TextStyle(
                        fontFamily: AppFonts.ui,
                        fontSize: AppTextSize.title,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
            DecoratedSliver(
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerLowest,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                shadows: AppShadows.soft(scheme),
              ),
              sliver: SliverPadding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                sliver: SliverList.separated(
                  itemCount: suras.length,
                  separatorBuilder: (_, _) => Divider(
                    height: AppBorders.hairline,
                    thickness: AppBorders.hairline,
                    indent: 64,
                    color: scheme.outlineVariant,
                  ),
                  itemBuilder: (context, i) => _SuraRow(
                    reciterId: reciter.id,
                    sura: suras[i],
                    color: look.light,
                    state: state,
                    downloads: downloads,
                  ),
                ),
              ),
            ),
            if (kept.bytes > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      onPressed: () async {
                        final yes = await _confirm(
                          context,
                          title: l10n.quranDownloadRemoveTitle,
                          body: l10n.quranDownloadRemoveBody(
                            fileSize(context, kept.bytes),
                          ),
                          action: l10n.quranDownloadRemove,
                        );
                        if (yes) await downloads.remove(reciter.id);
                      },
                      child: Text(l10n.quranDownloadRemoveAll),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The whole mushaf at once: the button that starts it, then how far it is.
class _Mushaf extends StatelessWidget {
  const _Mushaf({
    required this.reciter,
    required this.look,
    required this.state,
    required this.downloads,
  });

  final Reciter reciter;
  final ReciterLook look;
  final RecitationDownloadsState state;
  final RecitationDownloadsCubit downloads;

  String _title(BuildContext context) =>
      SuraRecitations.missing(reciter.id).isEmpty
      ? context.l10n.quranDownloadMushaf
      : context.l10n.quranDownloadAvailable;

  Future<void> _start(BuildContext context) async {
    final l10n = context.l10n;
    final (name, _) = reciterNames(context, reciter.name);
    final all = RecitationSizes.mushaf(reciter.id);
    final yes = await _confirm(
      context,
      title: _title(context),
      body: all == null
          ? l10n.quranDownloadMushafBodyPlain(name)
          : l10n.quranDownloadMushafBody(name, fileSize(context, all)),
      action: l10n.quranDownloadStart,
    );
    if (yes) downloads.downloadMushaf(reciter.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final kept = state.of(reciter.id);
    final size = RecitationSizes.mushaf(reciter.id);
    final color = Color.lerp(look.light, look.deep, 0.35)!;

    if (kept.total >= RecitationSizes.versesOf(reciter.id)) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(Icons.check, size: 20, color: scheme.onSurface),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              '${l10n.quranDownloadWhole} · ${fileSize(context, kept.bytes)}',
              style: TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      );
    }
    if (!state.isQueued(reciter.id)) {
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          shape: const StadiumBorder(),
          backgroundColor: color,
          foregroundColor: const Color(0xFFFFFBF2),
        ),
        onPressed: () => _start(context),
        child: Column(
          children: [
            Text(
              _title(context),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (size != null)
              Text(
                l10n.quranDownloadAbout(fileSize(context, size)),
                style: const TextStyle(
                  fontFamily: AppFonts.ui,
                  fontSize: AppTextSize.meta,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      );
    }

    // What was asked for, and how much of it is here.
    var asked = 0;
    var done = 0;
    for (var sura = 1; sura <= RecitationSizes.suras; sura++) {
      final here = kept.verses[sura] ?? 0;
      if (state.isQueued(reciter.id, sura)) {
        asked += RecitationSizes.versesBy(reciter.id, sura);
        done += here;
      } else if (state.isWhole(reciter.id, sura)) {
        asked += here;
        done += here;
      }
    }
    final digits = context.digits;
    final stopped = switch (state.status) {
      DownloadStatus.paused || DownloadStatus.storageFull => true,
      _ => false,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLowest,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        shadows: AppShadows.soft(scheme),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              switch (state.status) {
                DownloadStatus.idle ||
                DownloadStatus.running => l10n.quranDownloadRunning(
                  digits.format(done),
                  digits.format(asked),
                ),
                DownloadStatus.paused => l10n.quranDownloadPaused,
                DownloadStatus.waitingForWifi => l10n.quranDownloadWifi,
                DownloadStatus.waitingForConnection =>
                  l10n.quranDownloadConnection,
                DownloadStatus.storageFull => l10n.quranDownloadStorage,
              },
              style: TextStyle(
                fontFamily: AppFonts.ui,
                fontSize: AppTextSize.body,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: asked == 0 ? 0 : done / asked,
                minHeight: 8,
                color: look.light,
                backgroundColor: look.light.withValues(alpha: 0.18),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: stopped ? downloads.resume : downloads.pause,
                  child: Text(
                    stopped
                        ? l10n.quranDownloadResume
                        : l10n.quranDownloadPause,
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  onPressed: () => downloads.cancel(reciter.id),
                  child: Text(l10n.quranDownloadCancel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuraRow extends StatelessWidget {
  const _SuraRow({
    required this.reciterId,
    required this.sura,
    required this.color,
    required this.state,
    required this.downloads,
  });

  final int reciterId;
  final int sura;
  final Color color;
  final RecitationDownloadsState state;
  final RecitationDownloadsCubit downloads;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = suraName(context, sura);
    final whole = state.isWhole(reciterId, sura);
    final queued = !whole && state.isQueued(reciterId, sura);
    final size = RecitationSizes.sura(reciterId, sura);
    final label = whole
        ? l10n.quranDownloadSuraRemove(name)
        : queued
        ? l10n.quranDownloadSuraWaiting(name)
        : l10n.quranDownloadSura(name);

    Future<void> tap() async {
      if (queued) return downloads.cancel(reciterId, sura: sura);
      if (!whole) return downloads.downloadSura(reciterId, sura);
      final yes = await _confirm(
        context,
        title: l10n.quranDownloadRemoveTitle,
        body: '${l10n.quranDownloadSuraRemove(name)}.',
        action: l10n.quranDownloadRemove,
      );
      if (yes) await downloads.remove(reciterId, sura: sura);
    }

    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: tap,
        child: InkWell(
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 32),
                  child: Text(
                    context.digits.format(sura),
                    style: TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: AppTextSize.meta,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontFamily: AppFonts.ui,
                          fontSize: AppTextSize.body,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (whole || size != null)
                        Text(
                          whole
                              ? l10n.quranDownloadOnDevice
                              : l10n.quranDownloadAbout(
                                  fileSize(context, size!),
                                ),
                          style: TextStyle(
                            fontFamily: AppFonts.ui,
                            fontSize: 13,
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox.square(
                  dimension: 34,
                  child: whole
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                          ),
                          child: const Center(
                            child: AppIcon(
                              Icons.check,
                              size: 18,
                              color: Color(0xFFFFFBF2),
                            ),
                          ),
                        )
                      : queued
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: state.progress(reciterId, sura),
                              strokeWidth: 3,
                              color: color,
                              backgroundColor: color.withValues(alpha: 0.18),
                            ),
                            Center(
                              child: AppIcon(
                                Icons.close,
                                size: 14,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: AppIcon(
                            Icons.download_rounded,
                            color: scheme.onSurface,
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
}

/// Everything kept on the device, by reciter, and how downloads behave.
class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final downloads = context.read<RecitationDownloadsCubit?>()!;
    final content = context.read<QuranContentCubit>();
    final voices = ReciterVoice.of(content.state.reciters);
    return BlocBuilder<RecitationDownloadsCubit, RecitationDownloadsState>(
      bloc: downloads,
      builder: (context, state) {
        final here = [
          for (final voice in voices)
            for (final reciter in voice.recordings)
              if (state.kept.containsKey(reciter.id) ||
                  state.isQueued(reciter.id))
                (voice, reciter),
        ];
        return _Ground(
          title: l10n.quranDownloads,
          look: here.firstOrNull?.$1.look,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.quranDownloadsTotal,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: AppTextSize.meta,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: context.motion(AppMotion.medium),
                    child: FittedBox(
                      key: ValueKey(state.bytes ~/ 1000000),
                      fit: BoxFit.scaleDown,
                      child: Text(
                        fileSize(context, state.bytes),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.ui,
                          fontSize: 40,
                          height: 1.4,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (here.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      child: Text(
                        l10n.quranDownloadsEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.ui,
                          fontSize: AppTextSize.body,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  for (final (voice, reciter) in here) ...[
                    _KeptReciter(
                      reciter: reciter,
                      look: voice.look,
                      bytes: state.of(reciter.id).bytes,
                      onTap: () => Navigator.of(context).push(
                        appRoute<void>(
                          builder: (_) => ReciterDownloadsPage(
                            reciter: reciter,
                            look: voice.look,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SwitchRow(
                    title: l10n.quranKeepListened,
                    subtitle: l10n.quranKeepListenedBody,
                    value: state.keepListened,
                    onChanged: (on) => downloads.setKeepListened(on: on),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchRow(
                    title: l10n.quranMobileData,
                    subtitle: l10n.quranMobileDataBody,
                    value: state.mobileData,
                    onChanged: (on) => downloads.setMobileData(on: on),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.quranDownloadsCredit,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.ui,
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _KeptReciter extends StatelessWidget {
  const _KeptReciter({
    required this.reciter,
    required this.look,
    required this.bytes,
    required this.onTap,
  });

  final Reciter reciter;
  final ReciterLook look;
  final int bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (first, _) = reciterNames(context, reciter.name);
    const shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(28)),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: AppShadows.soft(scheme),
      ),
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                ReciterRosette(name: reciter.name, look: look, size: 60),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        first,
                        style: TextStyle(
                          fontFamily: AppFonts.ui,
                          fontSize: AppTextSize.body,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        // The size gets its own line under a reading's name: a dot between them
                        // would be left hanging where the line breaks.
                        [
                          recitationWay(context, reciter),
                          fileSize(context, bytes),
                        ].join(
                          SuraRecitations.riwayaOf(reciter.id) ==
                                  QuranRiwaya.hafs
                              ? ' · '
                              : '\n',
                        ),
                        style: TextStyle(
                          fontFamily: AppFonts.ui,
                          fontSize: AppTextSize.meta,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
