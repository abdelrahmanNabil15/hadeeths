import 'package:mynewapp/features/verse_video/domain/occasions.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';
import 'package:mynewapp/features/verse_video/presentation/painting/scenes/occasion_scene.dart';
import 'package:mynewapp/l10n/l10n.dart';

extension VideoLabels on AppLocalizations {
  String videoStyle(VideoStyle style) => switch (style) {
    VideoStyle.field => verseVideoStyleField,
    VideoStyle.milkyWay => verseVideoStyleMilkyWay,
    VideoStyle.loneTree => verseVideoStyleLoneTree,
    VideoStyle.valley => verseVideoStyleValley,
    VideoStyle.sunset => verseVideoStyleSunset,
    VideoStyle.dunes => verseVideoStyleDunes,
    VideoStyle.waves => verseVideoStyleWaves,
    VideoStyle.forest => verseVideoStyleForest,
    VideoStyle.peaks => verseVideoStylePeaks,
    VideoStyle.meadow => verseVideoStyleMeadow,
    VideoStyle.waterfall => verseVideoStyleWaterfall,
    VideoStyle.palms => verseVideoStylePalms,
    VideoStyle.stars => verseVideoStyleStars,
    VideoStyle.sea => verseVideoStyleSea,
    VideoStyle.window => verseVideoStyleWindow,
    VideoStyle.rosette => verseVideoStyleRosette,
    VideoStyle.day => verseVideoStyleDay,
    VideoStyle.aurora => verseVideoStyleAurora,
    VideoStyle.lanterns => verseVideoStyleLanterns,
    VideoStyle.rain => verseVideoStyleRain,
    VideoStyle.moon => verseVideoStyleMoon,
    VideoStyle.silk => verseVideoStyleSilk,
    VideoStyle.goldDust => verseVideoStyleGoldDust,
    VideoStyle.ripples => verseVideoStyleRipples,
    VideoStyle.journey => verseVideoStyleJourney,
    VideoStyle.manuscript => verseVideoStyleManuscript,
    VideoStyle.goldLeaf => verseVideoStyleGoldLeaf,
    VideoStyle.oneWord => verseVideoStyleOneWord,
    VideoStyle.carved => verseVideoStyleCarved,
    VideoStyle.nightInk => verseVideoStyleNightInk,
    VideoStyle.blossom => verseVideoStyleBlossom,
    VideoStyle.autumn => verseVideoStyleAutumn,
    VideoStyle.lavender => verseVideoStyleLavender,
    VideoStyle.snowfield => verseVideoStyleSnowfield,
    VideoStyle.oasis => verseVideoStyleOasis,
    VideoStyle.cloudSea => verseVideoStyleCloudSea,
    VideoStyle.moonSea => verseVideoStyleMoonSea,
    VideoStyle.olives => verseVideoStyleOlives,
    VideoStyle.duskDome => verseVideoStyleDuskDome,
    VideoStyle.courtyard => verseVideoStyleCourtyard,
    VideoStyle.sunbeams => verseVideoStyleSunbeams,
    VideoStyle.whiteMosque => verseVideoStyleWhiteMosque,
    VideoStyle.arches => verseVideoStyleArches,
    VideoStyle.doorway => verseVideoStyleDoorway,
    VideoStyle.lamps => verseVideoStyleLamps,
    VideoStyle.desertMosque => verseVideoStyleDesertMosque,
    VideoStyle.clouds => verseVideoStyleClouds,
    VideoStyle.fireflies => verseVideoStyleFireflies,
    VideoStyle.snow => verseVideoStyleSnow,
    VideoStyle.petals => verseVideoStylePetals,
    VideoStyle.skyLanterns => verseVideoStyleSkyLanterns,
    VideoStyle.galaxy => verseVideoStyleGalaxy,
    VideoStyle.glass => verseVideoStyleGlass,
    VideoStyle.gradient => verseVideoStyleGradient,
    VideoStyle.minimal => verseVideoStyleMinimal,
    VideoStyle.neon => verseVideoStyleNeon,
    VideoStyle.emerald => verseVideoStyleEmerald,
    VideoStyle.sand => verseVideoStyleSand,
    VideoStyle.ramadan => verseVideoStyleRamadan,
    VideoStyle.friday => verseVideoStyleFriday,
    VideoStyle.lastTen => verseVideoStyleLastTen,
    VideoStyle.eidFitr => verseVideoStyleEidFitr,
  };

  String videoFamily(VideoFamily family) => switch (family) {
    VideoFamily.nature => verseVideoNature,
    VideoFamily.mosques => verseVideoMosques,
    VideoFamily.motion => verseVideoMotion,
    VideoFamily.script => verseVideoScript,
    VideoFamily.occasions => verseVideoOccasions,
  };

  /// What is written over an occasion on [day]; null for the other styles.
  OccasionTitle? occasionTitle(
    VideoStyle style,
    OccasionDay day,
    String Function(int number) digits,
  ) {
    OccasionTitle title(
      String text, {
      String over = '',
      String under = '',
      (String, String)? count,
      bool blessing = false,
    }) => (
      over: over,
      lines: [if (text.isNotEmpty) ...text.split('\n')],
      count: count,
      under: under,
      blessing: blessing,
    );
    final left = day.countdown;
    return switch (style) {
      VideoStyle.ramadan when left != null => title(
        '',
        over: verseVideoRamadanIn,
        count: (digits(left + 1), digits(left)),
        under: verseVideoRamadanDays(left),
      ),
      VideoStyle.ramadan => title(verseVideoRamadanTitle),
      VideoStyle.friday => title(
        verseVideoFridayTitle,
        over: verseVideoFridayOver,
        blessing: true,
      ),
      VideoStyle.lastTen => title(
        verseVideoLastTenTitle,
        under: verseVideoLastTenUnder,
      ),
      VideoStyle.eidFitr => title(verseVideoEidFitrTitle),
      _ => null,
    };
  }

  String videoMood(VideoMood mood) => switch (mood) {
    VideoMood.cinema => verseVideoMoodCinema,
    VideoMood.oldFilm => verseVideoMoodOldFilm,
    VideoMood.natural => verseVideoMoodNatural,
    VideoMood.warm => verseVideoMoodWarm,
    VideoMood.moonlight => verseVideoMoodMoonlight,
  };
}
