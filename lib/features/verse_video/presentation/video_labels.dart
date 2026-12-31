import 'package:mynewapp/features/verse_video/domain/video_look.dart';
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
  };

  String videoFamily(VideoFamily family) => switch (family) {
    VideoFamily.nature => verseVideoNature,
    VideoFamily.motion => verseVideoMotion,
    VideoFamily.script => verseVideoScript,
  };

  String videoMood(VideoMood mood) => switch (mood) {
    VideoMood.cinema => verseVideoMoodCinema,
    VideoMood.oldFilm => verseVideoMoodOldFilm,
    VideoMood.natural => verseVideoMoodNatural,
    VideoMood.warm => verseVideoMoodWarm,
    VideoMood.moonlight => verseVideoMoodMoonlight,
  };
}
