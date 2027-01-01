// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Prophetic Hadiths';

  @override
  String get homeIntro => 'Browse hadiths by topic, or search by a word.';

  @override
  String get mainCategories => 'Main categories';

  @override
  String get noCategories => 'No categories';

  @override
  String get categoryUnavailable => 'This category is unavailable';

  @override
  String get allHadithsInCategory => 'All hadiths in this category';

  @override
  String tileSemantics(String title, String count) {
    return '$title, $count';
  }

  @override
  String get noHadithsInCategory => 'No hadiths in this category';

  @override
  String get errorNoConnection => 'No internet connection';

  @override
  String get errorTimeout => 'The connection timed out';

  @override
  String get errorServer => 'Server error. Please try again later';

  @override
  String get errorNotFound => 'This content isn\'t available';

  @override
  String get errorParse => 'The data received couldn\'t be read';

  @override
  String get errorUnexpected => 'Something went wrong';

  @override
  String get retry => 'Try again';

  @override
  String get loading => 'Loading';

  @override
  String get shareHadith => 'Share hadith';

  @override
  String get share => 'Share';

  @override
  String get explanation => 'Explanation';

  @override
  String get benefits => 'Benefits';

  @override
  String get wordMeanings => 'Word meanings';

  @override
  String get sources => 'Sources';

  @override
  String get sourceCredit => 'Source: HadeethEnc.com';

  @override
  String get searchHint => 'Search hadiths';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchPrompt =>
      'Type a word or phrase to search the text of the hadiths.';

  @override
  String searchTooShort(int min) {
    return 'Type at least $min characters.';
  }

  @override
  String searchNoResults(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String searchTruncated(int count) {
    return 'Showing the first $count results only. Refine your search for better matches.';
  }

  @override
  String searchResultCount(int count) {
    return '$count results';
  }

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Device language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'Appearance';

  @override
  String get themeSystem => 'Match device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get textSize => 'Text size';

  @override
  String get textSizeSmaller => 'Smaller text';

  @override
  String get textSizeLarger => 'Larger text';

  @override
  String get textSizeSample =>
      'Narrated Abu Hurayrah (may Allah be pleased with him)';

  @override
  String get aboutTitle => 'Sources and rights';

  @override
  String get aboutContentHeading => 'Content';

  @override
  String get aboutContentBody =>
      'Hadiths, explanations and translations come from HadeethEnc.com and are shown exactly as published.';

  @override
  String get aboutAdhkarBody =>
      'The adhkar are from “Hisn al-Muslim” by Sa’id ibn Ali ibn Wahf al-Qahtani, shown as published, through two open datasets under the MIT licence: “Morning-And-Evening-Adhkar-DB” for the morning and evening adhkar with their references, virtues and translation, and “Islamic-Pro Azkar API” for after the prayer, before sleeping and on waking. The words with the Tasbeeh counter (the glorification, praise, takbir and tahleel after the prayer) are from Sahih Muslim (597).';

  @override
  String get aboutFontsHeading => 'Fonts';

  @override
  String get rateApp => 'Rate Sakina';

  @override
  String get aboutFontsBody =>
      'Cairo and Amiri, under the SIL Open Font License 1.1.';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version of Sakina is no longer supported. Please update from the store to keep using it.';

  @override
  String get updateRequiredButton => 'Update now';

  @override
  String get aboutPrivacyHeading => 'Privacy';

  @override
  String get aboutPrivacyBody =>
      'The app collects no personal data. It needs the internet to load content, keeps copies of what you open on your device for offline reading, and you can turn that off or clear it in Settings.';

  @override
  String get offlineCopies => 'Offline reading';

  @override
  String get offlineCopiesHint =>
      'Keep the hadiths you open on this device so you can read them without internet.';

  @override
  String get clearSavedCopies => 'Clear saved copies';

  @override
  String get savedCopiesCleared => 'Saved copies cleared';

  @override
  String get digitsHeading => 'Numerals';

  @override
  String get digitsAutomatic => 'Match the language';

  @override
  String get digitsArabicIndic => 'Arabic-Indic (٠١٢٣)';

  @override
  String get digitsWestern => 'Western (0123)';

  @override
  String get ayahMarkerStyleHeading => 'Ayah marker';

  @override
  String get ayahMarkerStyleRosette => 'Rosette (default)';

  @override
  String get ayahMarkerStyleMushafGlyph => 'Mushaf glyph (Amiri)';

  @override
  String get ayahMarkerStyleScheherazadeColor =>
      'Mushaf glyph, full colour (Scheherazade)';

  @override
  String get ayahMarkerStyleMushafFont =>
      'Madinah mushaf ornament (King Fahd Complex font)';

  @override
  String get mushafLayoutStyleHeading => 'Page layout';

  @override
  String get mushafLayoutStyleMadinah15 =>
      '15 lines, as the Madinah mushaf (default)';

  @override
  String get mushafLayoutStyleFlowing => 'Running paragraph';

  @override
  String get surahHeaderStyleHeading => 'Surah header (running paragraph)';

  @override
  String get surahHeaderStyleMadinah => 'Madinah mushaf style (default)';

  @override
  String get surahHeaderStyleBanner => 'Simple banner';

  @override
  String get navHadiths => 'Hadiths';

  @override
  String get navHome => 'Home';

  @override
  String get navQuran => 'Quran';

  @override
  String get navPrayer => 'Prayer';

  @override
  String get navMore => 'More';

  @override
  String get adhkarTitle => 'Adhkar';

  @override
  String get moreAdhkarBlurb => 'Morning, evening, sleep and after prayer';

  @override
  String get adhkarMorning => 'Morning adhkar';

  @override
  String get adhkarEvening => 'Evening adhkar';

  @override
  String get adhkarAfterPrayer => 'After the prayer';

  @override
  String get adhkarSleep => 'Before sleeping';

  @override
  String get adhkarWaking => 'On waking';

  @override
  String get adhkarNow => 'Right now';

  @override
  String get adhkarAll => 'All adhkar';

  @override
  String get adhkarStart => 'Start';

  @override
  String get adhkarContinue => 'Continue';

  @override
  String get adhkarRestart => 'Start again';

  @override
  String get adhkarFinish => 'Done';

  @override
  String adhkarProgress(Object done, Object total) {
    return '$done of $total';
  }

  @override
  String adhkarCountLabel(Object count, Object said) {
    return 'Said $said of $count times';
  }

  @override
  String get adhkarTapHint => 'Tap to count';

  @override
  String adhkarRepeat(Object count) {
    return 'Repeat: $count';
  }

  @override
  String get adhkarVirtue => 'Virtue';

  @override
  String get adhkarReference => 'Reference';

  @override
  String adhkarDoneTitle(Object category) {
    return 'You completed $category';
  }

  @override
  String get adhkarNext => 'Next dhikr';

  @override
  String get adhkarPrevious => 'Previous dhikr';

  @override
  String adhkarPosition(Object index, Object total) {
    return 'Dhikr $index of $total';
  }

  @override
  String get adhkarSource =>
      'Source: “Hisn al-Muslim” by Sa’id ibn Ali ibn Wahf al-Qahtani.';

  @override
  String get adhkarLoadFailed => 'The adhkar could not be opened.';

  @override
  String get adhkarRetry => 'Try again';

  @override
  String get moreToolsHeading => 'Your tools';

  @override
  String get moreAppHeading => 'The app';

  @override
  String get moreRamadanHeading => 'Ramadan';

  @override
  String get tipNext => 'Next';

  @override
  String get tipDone => 'Got it';

  @override
  String get tipSkip => 'Skip';

  @override
  String get tipKhatmaTitle => 'Khatma';

  @override
  String get tipKhatmaBody =>
      'Choose how long it takes, and the app works out what to read each day.';

  @override
  String get tipRecitationTitle => 'Reciters and downloads';

  @override
  String get tipRecitationBody =>
      'Choose a reciter, and download the recitation to hear it offline.';

  @override
  String get tipRiwayatTitle => 'Warsh and Qalun';

  @override
  String get tipRiwayatBody =>
      'Change the reading here. The coloured words are where it differs from Hafs: tap one to hear the difference.';

  @override
  String get tipShareTitle => 'Share a verse as a picture';

  @override
  String get tipShareBody =>
      'Press and hold a verse, then choose “Share verses”.';

  @override
  String get tipQadaBody =>
      'Note the days you owe, and mark each one you fast.';

  @override
  String get tipGreetingsBody =>
      'Choose a design and a greeting, write your name, then share the card.';

  @override
  String get moreTasbeehBlurb => 'Count, with or without a target';

  @override
  String get moreTrackerBlurb => 'Mark today\'s prayers';

  @override
  String get moreFavoritesBlurb => 'Hadiths you saved';

  @override
  String get navigationLabel => 'Main sections';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get comingSoonBody =>
      'This section is being prepared and is not available yet.';

  @override
  String get prayerTimesTitle => 'Prayer times';

  @override
  String get prayerSetupTitle => 'Set your location';

  @override
  String get prayerSetupBody =>
      'Prayer times depend on where you are. Choose how to set your place.';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get locationExplainTitle => 'Use your location?';

  @override
  String get locationExplainBody =>
      'The app reads your position now, then when you open it, only to calculate prayer times for where you are. It is not tracked or shared, and it is kept only to about a kilometre. You can turn the updates off in Settings, or choose a city instead.';

  @override
  String get followPlaceTitle => 'Update my location automatically';

  @override
  String get followPlaceHint =>
      'When you open the app, so the times and the qibla stay right when you travel.';

  @override
  String get followPlaceAsk => 'Update the times when you travel?';

  @override
  String get followPlaceAskBody =>
      'The app reads your location only when you open it, and updates the times and the qibla if you have moved. It stays on your phone, and you can turn this off in Settings.';

  @override
  String get followPlaceYes => 'Update automatically';

  @override
  String get followPlaceNo => 'No, thanks';

  @override
  String get placeUpdated => 'Times updated for your location';

  @override
  String get continueAction => 'Continue';

  @override
  String get notNow => 'Not now';

  @override
  String get locating => 'Finding your location…';

  @override
  String get locationDenied =>
      'Location permission was not granted. You can try again or choose a city.';

  @override
  String get locationNeedsSettings =>
      'Location permission is turned off for this app. Open the settings to allow it, or choose a city.';

  @override
  String get locationServiceDisabled =>
      'Location is switched off on this device. Switch it on, or choose a city.';

  @override
  String get locationTimeout =>
      'Your position could not be found in time. Try again, or choose a city.';

  @override
  String get locationUnavailable =>
      'Your position is not available right now. Try again, or choose a city.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get cityPickerTitle => 'Choose a city';

  @override
  String get citySearchHint => 'Search cities';

  @override
  String cityNoResults(String query) {
    return 'No city matches “$query”';
  }

  @override
  String get currentLocation => 'Current location';

  @override
  String get changeLocation => 'Change location';

  @override
  String get nextPrayerLabel => 'Next prayer';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get methodHeading => 'Calculation method';

  @override
  String get methodEgyptian => 'Egyptian General Authority of Survey';

  @override
  String get methodUmmAlQura => 'Umm al-Qura University, Makkah';

  @override
  String get methodMuslimWorldLeague => 'Muslim World League';

  @override
  String get methodKarachi => 'University of Islamic Sciences, Karachi';

  @override
  String get methodNorthAmerica => 'Islamic Society of North America';

  @override
  String methodAngles(String fajr, String isha) {
    return 'Fajr $fajr°, Isha $isha°';
  }

  @override
  String methodInterval(String fajr, String minutes) {
    return 'Fajr $fajr°, Isha $minutes minutes after Maghrib';
  }

  @override
  String get methodAutoCountry => 'Chosen automatically for your country';

  @override
  String get methodAutoGeneral =>
      'No method specific to your country is offered yet, so the general one is used';

  @override
  String get methodByYou => 'Chosen by you';

  @override
  String get prayerDisclaimer =>
      'Calculated times can differ by a few minutes from your local mosque or official timetable.';

  @override
  String get calculationFailed =>
      'Prayer times cannot be calculated for this place.';

  @override
  String get aboutPlacesHeading => 'Places';

  @override
  String get aboutPlacesBody =>
      'City names, positions and time zones: GeoNames (geonames.org), licence CC BY 4.0. Country borders: Natural Earth, public domain. Prayer times are calculated on your device with the adhan_dart library (MIT).';

  @override
  String get aboutPrivacyLocation =>
      'If you choose “Use my location”, your position is read then, and again when you open the app while automatic updates are on. It is never read while the app is closed, is kept only to about a kilometre on this device, and is never sent anywhere. Choosing a city needs no permission.';

  @override
  String get hijriHeading => 'Hijri date';

  @override
  String get hijriReferenceUmmAlQura => 'Umm al-Qura (Saudi Arabia)';

  @override
  String get hijriReferenceUmmAlQuraNote =>
      'The official calendar of Saudi Arabia, from published tables.';

  @override
  String get hijriReferenceFcna => 'FCNA (calculated)';

  @override
  String get hijriReferenceFcnaNote =>
      'Calculated from the new moon. Not yet checked against an official table.';

  @override
  String get hijriAdjustHeading => 'Correct by days';

  @override
  String get hijriAdjustHint =>
      'Use this to follow your country\'s announcement. A calendar worked out in advance can differ by a day from the moon-sighting announcement.';

  @override
  String get hijriAdjustMinus2 => '2 days earlier';

  @override
  String get hijriAdjustMinus1 => '1 day earlier';

  @override
  String get hijriAdjustNone => 'No correction';

  @override
  String get hijriAdjustPlus1 => '1 day later';

  @override
  String get hijriAdjustPlus2 => '2 days later';

  @override
  String get hijriYearSuffix => 'AH';

  @override
  String get hijriChangesAtMaghrib => 'The Hijri date changes at Maghrib.';

  @override
  String get hijriMonth1 => 'Muharram';

  @override
  String get hijriMonth2 => 'Safar';

  @override
  String get hijriMonth3 => 'Rabi al-Awwal';

  @override
  String get hijriMonth4 => 'Rabi al-Thani';

  @override
  String get hijriMonth5 => 'Jumada al-Ula';

  @override
  String get hijriMonth6 => 'Jumada al-Akhira';

  @override
  String get hijriMonth7 => 'Rajab';

  @override
  String get hijriMonth8 => 'Shaban';

  @override
  String get hijriMonth9 => 'Ramadan';

  @override
  String get hijriMonth10 => 'Shawwal';

  @override
  String get hijriMonth11 => 'Dhu al-Qada';

  @override
  String get hijriMonth12 => 'Dhu al-Hijja';

  @override
  String get gregMonth1 => 'January';

  @override
  String get gregMonth2 => 'February';

  @override
  String get gregMonth3 => 'March';

  @override
  String get gregMonth4 => 'April';

  @override
  String get gregMonth5 => 'May';

  @override
  String get gregMonth6 => 'June';

  @override
  String get gregMonth7 => 'July';

  @override
  String get gregMonth8 => 'August';

  @override
  String get gregMonth9 => 'September';

  @override
  String get gregMonth10 => 'October';

  @override
  String get gregMonth11 => 'November';

  @override
  String get gregMonth12 => 'December';

  @override
  String get weekday1 => 'Monday';

  @override
  String get weekday2 => 'Tuesday';

  @override
  String get weekday3 => 'Wednesday';

  @override
  String get weekday4 => 'Thursday';

  @override
  String get weekday5 => 'Friday';

  @override
  String get weekday6 => 'Saturday';

  @override
  String get weekday7 => 'Sunday';

  @override
  String get qiblaHeading => 'Qibla';

  @override
  String qiblaBearing(String degrees) {
    return '$degrees° from true north, clockwise';
  }

  @override
  String qiblaDistance(String km) {
    return 'About $km km to the Kaaba';
  }

  @override
  String get qiblaHere => 'You are at the Kaaba.';

  @override
  String get qiblaNote =>
      'This is the direction on the map (true north), not a compass reading. A phone compass points to magnetic north, which can differ by several degrees or more depending on where you are.';

  @override
  String get qiblaDetails => 'About the direction and the compass';

  @override
  String get qiblaNeedsPlace => 'Set your location first to find the Qibla.';

  @override
  String get compassN => 'North';

  @override
  String get compassNE => 'North-east';

  @override
  String get compassE => 'East';

  @override
  String get compassSE => 'South-east';

  @override
  String get compassS => 'South';

  @override
  String get compassSW => 'South-west';

  @override
  String get compassW => 'West';

  @override
  String get compassNW => 'North-west';

  @override
  String get compassUse => 'Use the compass';

  @override
  String get compassStop => 'Stop the compass';

  @override
  String get compassStarting => 'Reading the compass…';

  @override
  String get compassUnavailable =>
      'This phone has no compass sensor, or it could not be read. The direction above still works.';

  @override
  String get compassModelExpired =>
      'The magnetic correction data is out of date. Update the app to use the compass. The direction above still works.';

  @override
  String get compassInterference =>
      'Move the phone slowly in a figure 8 to calibrate the compass. If that does not help, move away from metal or magnets, or take off the phone case.';

  @override
  String get compassCalibrate =>
      'If the arrow jumps, move the phone slowly in a figure 8.';

  @override
  String get compassHoldFlat =>
      'Hold the phone flat with its top edge pointing ahead, or upright with its back pointing ahead.';

  @override
  String compassTurnRight(String degrees) {
    return 'Turn right $degrees°';
  }

  @override
  String compassTurnLeft(String degrees) {
    return 'Turn left $degrees°';
  }

  @override
  String get compassAligned => 'You are facing the Qibla';

  @override
  String compassCorrection(String degrees) {
    return 'Correction from magnetic to true north: $degrees°';
  }

  @override
  String get compassPrivacy =>
      'The compass uses the phone\'s motion sensors only while it is on. Nothing is stored or sent.';

  @override
  String get compassUnreliable => 'The compass needs calibrating';

  @override
  String reminderNow(String prayer) {
    return 'Time for $prayer prayer';
  }

  @override
  String get reminderSunriseNow => 'Sunrise now';

  @override
  String get reminderTestTitle => 'Test reminder';

  @override
  String get reminderTestBody => 'This is how prayer reminders will appear.';

  @override
  String get reminderChannelSoundVibrate => 'Prayer reminders';

  @override
  String get reminderChannelSound => 'Prayer reminders (no vibration)';

  @override
  String get reminderChannelVibrate => 'Prayer reminders (silent, vibrating)';

  @override
  String get reminderChannelSilent => 'Prayer reminders (silent)';

  @override
  String get reminderChannelDescription => 'Notifications at prayer times';

  @override
  String get remindersHeading => 'Reminders';

  @override
  String get remindersSwitch => 'Remind me at prayer times';

  @override
  String get remindersOff => 'Reminders are off.';

  @override
  String get remindersExplainTitle => 'Allow notifications?';

  @override
  String get remindersExplainBody =>
      'To remind you at prayer times, the app needs to show notifications. The reminders are made on your device, nothing is sent anywhere, and they never contain your location.';

  @override
  String get remindersDenied =>
      'Notifications are turned off for this app, so reminders cannot appear. Open the settings to allow them.';

  @override
  String get remindersNeedPlace =>
      'Set your location first, so the app knows the prayer times.';

  @override
  String get remindersWhich => 'Which times';

  @override
  String get remindersLead => 'How long before';

  @override
  String get remindersLeadNone => 'At the time';

  @override
  String get remindersSound => 'Sound';

  @override
  String get remindersSoundSystem => 'The phone\'s notification sound';

  @override
  String get remindersSoundSilent => 'Silent';

  @override
  String get remindersVibrate => 'Vibrate';

  @override
  String get remindersTest => 'Send a test reminder';

  @override
  String get remindersTiming =>
      'With exact timing off, the system can deliver a reminder late, sometimes by up to an hour, when the phone is saving power.';

  @override
  String get remindersFailed =>
      'Some reminders could not be scheduled. They will be tried again when the app is opened.';

  @override
  String remindersNext(String prayer, String time) {
    return 'Next reminder: $prayer, $time';
  }

  @override
  String reminderSoon(int minutes, String prayer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$prayer prayer in $minutes minutes',
      one: '$prayer prayer in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String reminderSunriseSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Sunrise in $minutes minutes',
      one: 'Sunrise in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String remindersLeadMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes before',
      one: '1 minute before',
    );
    return '$_temp0';
  }

  @override
  String remindersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders scheduled',
      one: '1 reminder scheduled',
      zero: 'No reminders scheduled',
    );
    return '$_temp0';
  }

  @override
  String get remindersExact => 'Exact timing';

  @override
  String get remindersExactHint =>
      'Asks Android to deliver each reminder at its time. This needs “Alarms & reminders” access for this app; without it, reminders may arrive late.';

  @override
  String get remindersExactExplainTitle => 'Allow exact timing?';

  @override
  String get remindersExactExplainBody =>
      'Without it, Android may deliver a reminder late, sometimes by up to an hour, when the phone is saving power. With it, Android can deliver reminders at their time. The next screen is Android\'s own settings page for this permission. If you do not allow it, reminders still work but may be late.';

  @override
  String get remindersExactMissing =>
      'Exact timing is not allowed for this app, so reminders may arrive late. Open the settings to allow “Alarms & reminders”.';

  @override
  String get trackerTitle => 'Prayer tracker';

  @override
  String get trackerIntro =>
      'Mark the prayers you have prayed. This stays on your phone only.';

  @override
  String get trackerToday => 'Today';

  @override
  String trackerCount(String count, String total) {
    return '$count of $total prayed';
  }

  @override
  String get trackerSaveFailed =>
      'Could not save that change, so it was taken back. Try again.';

  @override
  String get trackerUnavailable =>
      'Storage is not available on this phone, so the tracker cannot be used.';

  @override
  String get trackerDelete => 'Delete tracker data';

  @override
  String get trackerDeleteTitle => 'Delete all tracker data?';

  @override
  String get trackerDeleteBody =>
      'This removes every marked prayer from this phone. It cannot be undone.';

  @override
  String get trackerDeleteConfirm => 'Delete';

  @override
  String trackerDayLabel(String day, String count, String total) {
    return '$day, $count of $total prayed';
  }

  @override
  String trackerNow(Object prayer) {
    return 'Now: $prayer';
  }

  @override
  String get trackerAccepted => 'May Allah accept it from you';

  @override
  String trackerPrayerLabel(Object prayer, Object time) {
    return '$prayer, $time';
  }

  @override
  String get trackerOptions => 'Options';

  @override
  String get trackerPreviousMonth => 'Previous month';

  @override
  String get trackerNextMonth => 'Next month';

  @override
  String get homeChoosePlace =>
      'Choose your city to see the prayer times here.';

  @override
  String get homeChoosePlaceAction => 'Choose city';

  @override
  String homeNextLabel(Object countdown, Object prayer, Object time) {
    return '$prayer at $time, $countdown';
  }

  @override
  String homeAdhkarCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adhkar',
      one: '1 dhikr',
    );
    return '$_temp0';
  }

  @override
  String homeAdhkarSaid(Object done, Object total) {
    return '$done of $total said';
  }

  @override
  String get homeAdhkarDone => 'Done for today';

  @override
  String get homeReadHadith => 'Read it with its explanation';

  @override
  String get homeToolsLabel => 'Tools';

  @override
  String get tasbeehTitle => 'Tasbeeh';

  @override
  String get tasbeehHint =>
      'Tap anywhere on the screen to count. The count is kept on this phone.';

  @override
  String tasbeehCountLabel(Object count) {
    return 'Count $count';
  }

  @override
  String tasbeehOfTarget(Object target) {
    return 'of $target';
  }

  @override
  String tasbeehDhikrSource(Object number) {
    return 'Sahih Muslim ($number)';
  }

  @override
  String get tasbeehTapHint => 'Tap to count';

  @override
  String get tasbeehTargetHeading => 'Target';

  @override
  String get tasbeehNoTarget => 'No target';

  @override
  String tasbeehRounds(Object rounds) {
    return 'Rounds completed: $rounds';
  }

  @override
  String get tasbeehTargetReached => 'Target reached';

  @override
  String get tasbeehUndo => 'Undo last';

  @override
  String get tasbeehReset => 'Reset';

  @override
  String get tasbeehResetTitle => 'Reset the counter?';

  @override
  String get tasbeehResetBody => 'The count goes back to zero.';

  @override
  String get tasbeehSaveFailed =>
      'The count could not be saved on this phone. You can keep counting, but it may be lost when the app closes.';

  @override
  String get favoritesTitle => 'Favourites';

  @override
  String get favoriteAdd => 'Add to favourites';

  @override
  String get favoriteRemove => 'Remove from favourites';

  @override
  String get favoritesEmpty =>
      'No favourites yet. Open a hadith and tap the bookmark to keep it here.';

  @override
  String favoritesFallbackTitle(Object id) {
    return 'Hadith $id';
  }

  @override
  String get favoritesClear => 'Clear favourites';

  @override
  String get favoritesClearTitle => 'Remove all favourites?';

  @override
  String get favoritesClearBody =>
      'This removes the list from this phone. The hadiths themselves are not affected.';

  @override
  String get favoritesClearConfirm => 'Remove';

  @override
  String get deleteAllHeading => 'Your data';

  @override
  String get deleteAllBody =>
      'Everything this app keeps about you is on this phone: your place and prayer choices, reminders, the tracker, the counter, favourites, saved copies and these settings.';

  @override
  String get deleteAllButton => 'Delete all my data';

  @override
  String get deleteAllTitle => 'Delete all your data?';

  @override
  String get deleteAllConfirmBody =>
      'This removes everything listed above from this phone and cancels scheduled reminders. It cannot be undone.';

  @override
  String get deleteAllConfirm => 'Delete everything';

  @override
  String get deleteAllDone => 'All your data was deleted.';

  @override
  String get deleteAllPartial =>
      'Some of your data could not be deleted. Try again.';

  @override
  String get aboutUserDataBody =>
      'Your place, reminders, the tracker, the counter and favourites are kept only on this phone and are never sent anywhere. Settings, then Delete all my data, removes them.';

  @override
  String get aboutCompassHeading => 'Compass';

  @override
  String get aboutCompassBody =>
      'The correction from magnetic to true north uses the World Magnetic Model 2025 (NOAA and the British Geological Survey), calculated on your device.';

  @override
  String get quranUnavailable =>
      'The Quran text is not included in this build yet.';

  @override
  String get quranContinue => 'Continue reading';

  @override
  String quranContinueAt(Object sura, Object verse) {
    return '$sura, verse $verse';
  }

  @override
  String get quranBookmarks => 'Bookmarks';

  @override
  String get quranNoBookmarks =>
      'No bookmarks yet. In a sura, press and hold a verse to bookmark it.';

  @override
  String get quranSearchHint => 'Search the Quran';

  @override
  String get quranSearchTooShort => 'Type at least 2 letters.';

  @override
  String quranSearchCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses found',
      one: '1 verse found',
    );
    return '$_temp0';
  }

  @override
  String get quranNoResults => 'No verse matches.';

  @override
  String get quranJump => 'Go to a verse';

  @override
  String get quranJumpSura => 'Sura number (1 to 114)';

  @override
  String get quranJumpVerseLabel => 'Verse number';

  @override
  String quranJumpVerse(Object max) {
    return 'Verse number (1 to $max)';
  }

  @override
  String get quranGo => 'Go';

  @override
  String quranVerses(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String quranVerseLabel(Object number) {
    return 'Verse $number';
  }

  @override
  String quranSuraTitle(Object name) {
    return 'Surah $name';
  }

  @override
  String quranJuz(Object number) {
    return 'Juz $number';
  }

  @override
  String quranPage(Object number) {
    return 'Page $number';
  }

  @override
  String get quranBookmarkAdd => 'Bookmark this verse';

  @override
  String get quranBookmarkRemove => 'Remove the bookmark';

  @override
  String get quranRiwaya => 'Riwaya (reading)';

  @override
  String get quranRiwayaHafs => 'Hafs from Asim';

  @override
  String get quranRiwayaWarsh => 'Warsh from Nafi';

  @override
  String get quranRiwayaQalun => 'Qalun from Nafi';

  @override
  String get quranRiwayaHafsWhere => 'The most widespread';

  @override
  String get quranRiwayaWarshWhere => 'The Maghreb and West Africa';

  @override
  String get quranRiwayaQalunWhere => 'Libya and Tunisia';

  @override
  String get quranRiwayaUnavailable =>
      'This riwaya could not be opened, so the mushaf stays in Hafs.';

  @override
  String get quranReadingOptions => 'Reading options';

  @override
  String get quranReadingMode => 'Reading mode';

  @override
  String get quranReadingModeMushaf => 'Mushaf';

  @override
  String get quranReadingModeVerseByVerse => 'Verse by verse';

  @override
  String get quranTranslation => 'Translation';

  @override
  String get quranChooseTranslation => 'Choose a translation';

  @override
  String get quranTranslationNone => 'No translation';

  @override
  String get quranTranslationSearchHint => 'Search by name, author or language';

  @override
  String get quranTranslationNoMatch => 'No translation matches.';

  @override
  String quranTranslationCredit(Object name) {
    return 'Translation: $name';
  }

  @override
  String get quranTafsir => 'Tafsir';

  @override
  String get quranChooseTafsir => 'Choose a tafsir';

  @override
  String get quranTafsirNone => 'No tafsir';

  @override
  String get quranTafsirSearchHint => 'Search by name, author or language';

  @override
  String get quranTafsirNoMatch => 'No tafsir matches.';

  @override
  String quranTafsirCredit(Object name) {
    return 'Tafsir: $name';
  }

  @override
  String get quranTafsirRead => 'Read the tafsir';

  @override
  String get quranTafsirDisclaimer =>
      'A scholar\'s interpretation, not the Quran itself.';

  @override
  String get quranRecitation => 'Recitation';

  @override
  String get quranChooseReciter => 'Choose a reciter';

  @override
  String get quranReciterNone => 'No reciter';

  @override
  String get quranReciters => 'Reciters';

  @override
  String get quranWordOther => 'Another word';

  @override
  String get quranSoundOther => 'Said another way';

  @override
  String get quranWordTip =>
      'Tap any coloured word to hear how it differs from Hafs.';

  @override
  String get quranWordTipDone => 'Got it';

  @override
  String get quranWordListen => 'Hear the difference';

  @override
  String get quranWordColours => 'Colour what differs from Hafs';

  @override
  String get quranWordColoursNote =>
      'The colours do not show every difference, such as how long a madd is held.';

  @override
  String quranRecitersOf(String riwaya) {
    return 'Reciters of $riwaya';
  }

  @override
  String get quranVerseDownload => 'Download this verse';

  @override
  String get quranVerseDownloading => 'Downloading the verse';

  @override
  String get quranReciterNoRecording =>
      'This reciter has no recording of this here. Choose another reciter.';

  @override
  String quranReciterMissing(String suras) {
    return 'Not available from this reciter: $suras';
  }

  @override
  String get quranDownloads => 'Downloads';

  @override
  String get quranDownloadReciter => 'Download this recitation';

  @override
  String get quranDownloadMushaf => 'Download the whole mushaf';

  @override
  String quranDownloadMushafBody(String reciter, String size) {
    return '$reciter\'s recitation will be kept in the app, about $size. Keep the app open while it downloads; if you close it, it goes on from where it stopped.';
  }

  @override
  String quranDownloadMushafBodyPlain(String reciter) {
    return '$reciter\'s recitation will be kept in the app. Keep the app open while it downloads; if you close it, it goes on from where it stopped.';
  }

  @override
  String get quranDownloadStart => 'Download';

  @override
  String get quranDownloadPause => 'Pause';

  @override
  String get quranDownloadResume => 'Resume';

  @override
  String get quranDownloadCancel => 'Cancel download';

  @override
  String get quranDownloadWhole => 'The whole mushaf is on your device';

  @override
  String quranDownloadRunning(String done, String total) {
    return 'Downloading: $done of $total verses';
  }

  @override
  String get quranDownloadPaused => 'The download is paused';

  @override
  String get quranDownloadWifi => 'Waiting for Wi-Fi';

  @override
  String get quranDownloadConnection =>
      'No connection; it will try again by itself';

  @override
  String get quranDownloadStorage =>
      'It could not be saved. Make sure there is enough space, then resume.';

  @override
  String quranDownloadSura(String sura) {
    return 'Download $sura';
  }

  @override
  String quranDownloadSuraRemove(String sura) {
    return 'Delete the recitation of $sura';
  }

  @override
  String quranDownloadSuraWaiting(String sura) {
    return '$sura is downloading; tap to cancel';
  }

  @override
  String get quranDownloadSuras => 'Suras';

  @override
  String get quranDownloadOnDevice => 'On device';

  @override
  String quranDownloadAbout(String size) {
    return 'About $size';
  }

  @override
  String get quranDownloadRemoveAll => 'Delete this reciter\'s recitations';

  @override
  String get quranDownloadRemoveTitle => 'Delete the recitation?';

  @override
  String quranDownloadRemoveBody(String size) {
    return '$size will be deleted from this device. You can download it again.';
  }

  @override
  String get quranDownloadRemove => 'Delete';

  @override
  String get quranDownloadsEmpty => 'No recitations kept yet';

  @override
  String get quranDownloadsTotal => 'Space used';

  @override
  String get quranKeepListened => 'Keep what I listen to';

  @override
  String get quranKeepListenedBody =>
      'Every verse you hear stays on your device, so it is not downloaded again.';

  @override
  String get quranMobileData => 'Download over mobile data';

  @override
  String get quranMobileDataBody => 'When off, downloads use Wi-Fi only.';

  @override
  String get quranDownloadsCredit =>
      'Recitations from Quran Foundation and MP3Quran.net, by the reciters named.';

  @override
  String sizeGigabytes(String size) {
    return '$size GB';
  }

  @override
  String sizeMegabytes(String size) {
    return '$size MB';
  }

  @override
  String get quranRecitersAll => 'All reciters';

  @override
  String get quranRecitersKnown => 'Well-known reciters';

  @override
  String get quranReciterSearch => 'Search by reciter\'s name';

  @override
  String get quranReciterSearchNone => 'No reciter by this name.';

  @override
  String quranSuraCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suras',
      one: '1 sura',
    );
    return '$_temp0';
  }

  @override
  String quranReciterOnly(String suras) {
    return 'Available from this reciter: $suras';
  }

  @override
  String get quranDownloadAvailable => 'Download all available suras';

  @override
  String get quranReciterChoose => 'Choose this reciter';

  @override
  String get quranReciterCurrent => 'Your reciter';

  @override
  String get quranStyleMurattal => 'Murattal';

  @override
  String get quranStyleMujawwad => 'Mujawwad';

  @override
  String get quranStyleMuallim => 'Teaching';

  @override
  String get quranListen => 'Listen';

  @override
  String get quranAudioPlay => 'Play';

  @override
  String get quranAudioPause => 'Pause';

  @override
  String get quranAudioPrevious => 'Previous verse';

  @override
  String get quranAudioNext => 'Next verse';

  @override
  String get quranAudioStop => 'Stop';

  @override
  String get quranAudioOptions => 'Recitation options';

  @override
  String get quranAudioSpeed => 'Speed';

  @override
  String get quranAudioRepeat => 'Repeat the verse';

  @override
  String get quranAudioRepeatOnce => 'Once';

  @override
  String get quranAudioSleep => 'Sleep timer';

  @override
  String get quranAudioSleepOff => 'Off';

  @override
  String quranAudioSleepMinutes(Object minutes) {
    return '$minutes min';
  }

  @override
  String quranAudioSleepAt(Object time) {
    return 'stops at $time';
  }

  @override
  String get quranAudioChangeReciter => 'Change reciter';

  @override
  String get quranQiraat => 'Qira\'at variations';

  @override
  String get quranQiraatNone =>
      'No approved Qira\'at variations for this verse.';

  @override
  String get quranQiraatDisclaimer =>
      'These are authentic, transmitted readings of the Qur\'an, not alternate interpretations.';

  @override
  String get quranQiraatCredit => 'Qira\'at data: Quran Foundation.';

  @override
  String get quranQiraatCategoryMeaning => 'Meaning';

  @override
  String get quranQiraatCategoryWording => 'Wording';

  @override
  String get quranQiraatCategoryPronunciation => 'Pronunciation';

  @override
  String get quranSearchTabQuran => 'Qur\'an text';

  @override
  String get quranTranslationSearchPrompt =>
      'Type a word to search the translation.';

  @override
  String get quranTranslationSearchNeedsEdition =>
      'Choose a translation first to search its text.';

  @override
  String get quranSearchLoadMore => 'Load more';

  @override
  String get quranSearchLoadMoreFailed => 'Couldn\'t load more results.';

  @override
  String get quranSurasHeading => 'Suras';

  @override
  String get quranCredit =>
      'Quran text: Tanzil Project (tanzil.net), used unchanged under its licence.';

  @override
  String get aboutQuranHeading => 'Quran text';

  @override
  String get aboutQuranBody =>
      'Tanzil Quran Text (Uthmani, Version 1.1), Copyright (C) 2007-2026 Tanzil Project. Licence: Creative Commons Attribution 3.0. The text is used exactly as published, without any change, with its copyright notice. Updates: tanzil.net.';

  @override
  String get shareAsText => 'Share as text';

  @override
  String get shareAsImage => 'Share as image';

  @override
  String get shareCardShareOne => 'Share the image';

  @override
  String shareCardShareMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Share the $count images',
    );
    return '$_temp0';
  }

  @override
  String get verseShare => 'Share verses';

  @override
  String verseSura(Object sura) {
    return 'Surah $sura';
  }

  @override
  String cardPublished(Object app) {
    return 'Shared from the $app app';
  }

  @override
  String get verseShareImage => 'Image';

  @override
  String get verseSharePage => 'Page';

  @override
  String get verseShareText => 'Text';

  @override
  String get verseCardTitle => 'Share verses';

  @override
  String verseReference(Object number, Object sura) {
    return 'Surah $sura, verse $number';
  }

  @override
  String verseReferenceRange(Object from, Object sura, Object to) {
    return 'Surah $sura, verses $from–$to';
  }

  @override
  String cardInvitation(Object app) {
    return 'Get $app · Android and iPhone';
  }

  @override
  String get verseFrom => 'From';

  @override
  String get verseTo => 'To';

  @override
  String get verseDesignMushaf => 'Mushaf page';

  @override
  String get verseDesignNight => 'Night';

  @override
  String get verseDesignMihrab => 'Mihrab';

  @override
  String get verseDesignEmerald => 'Emerald and gold';

  @override
  String get verseDesignDawn => 'Dawn';

  @override
  String get verseDesignIvory => 'Ivory';

  @override
  String get verseDesignLight => 'Light';

  @override
  String get verseVideo => 'Verse video';

  @override
  String get verseVideoMake => 'Make the video';

  @override
  String get verseVideoNature => 'Nature';

  @override
  String get verseVideoMotion => 'Motion';

  @override
  String get verseVideoScript => 'Script';

  @override
  String get verseVideoOccasions => 'Occasions';

  @override
  String get verseVideoVerse => 'Verse';

  @override
  String get verseVideoStyleRamadan => 'Ramadan';

  @override
  String get verseVideoStyleFriday => 'Friday';

  @override
  String get verseVideoStyleLastTen => 'Last ten nights';

  @override
  String get verseVideoStyleEidFitr => 'Eid al-Fitr';

  @override
  String get verseVideoRamadanIn => 'About';

  @override
  String verseVideoRamadanDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'days to Ramadan',
      one: 'day to Ramadan',
    );
    return '$_temp0';
  }

  @override
  String get verseVideoRamadanTitle => 'Ramadan';

  @override
  String get verseVideoFridayOver => 'Friday';

  @override
  String get verseVideoFridayTitle => 'Send blessings\nupon the Prophet';

  @override
  String get verseVideoLastTenTitle => 'The last\nten nights';

  @override
  String get verseVideoLastTenUnder => 'of Ramadan';

  @override
  String get verseVideoEidFitrTitle => 'Eid\nal-Fitr';

  @override
  String get verseVideoMoodCinema => 'Cinema';

  @override
  String get verseVideoMoodOldFilm => 'Old film';

  @override
  String get verseVideoMoodNatural => 'Natural';

  @override
  String get verseVideoMoodWarm => 'Warm';

  @override
  String get verseVideoMoodMoonlight => 'Moonlight';

  @override
  String get verseVideoReciter => 'Reciter';

  @override
  String get verseVideoSilent => 'No sound';

  @override
  String get verseVideoReciterChange => 'Choose a reciter';

  @override
  String get verseVideoLook => 'Look';

  @override
  String get verseVideoFrame => 'Size';

  @override
  String get verseVideoFrameFull => 'Full screen';

  @override
  String get verseVideoFrameBand => 'Wide band';

  @override
  String get verseVideoInk => 'Text colour';

  @override
  String get verseVideoInkWhite => 'White';

  @override
  String get verseVideoInkGold => 'Gold';

  @override
  String get verseVideoFont => 'Font';

  @override
  String get verseVideoFontMushaf => 'Mushaf';

  @override
  String get verseVideoFontAmiri => 'Amiri';

  @override
  String get verseVideoSurprise => 'Surprise me';

  @override
  String get verseVideoPreparing => 'Getting the recitation…';

  @override
  String verseVideoMaking(String percent) {
    return 'Making the video… $percent%';
  }

  @override
  String get verseVideoKeepOpen => 'Keep the app open until it is done.';

  @override
  String get verseVideoCancel => 'Cancel';

  @override
  String get verseVideoVoiceFailed =>
      'The recitation could not be loaded. Check your connection, or choose “No sound”.';

  @override
  String get verseVideoReady => 'The video is ready';

  @override
  String get verseVideoSave => 'Save to photos';

  @override
  String get verseVideoSaved => 'The video is in your photos';

  @override
  String get verseVideoSaveFailed =>
      'The video could not be saved to your photos';

  @override
  String get verseVideoShare => 'Share';

  @override
  String get verseVideoFailed => 'The video could not be made. Try again.';

  @override
  String verseVideoDesignLabel(String name, String reference) {
    return 'Video style: $name, $reference';
  }

  @override
  String get verseVideoStyleField => 'Wheat field';

  @override
  String get verseVideoStyleMilkyWay => 'Night lake';

  @override
  String get verseVideoStyleLoneTree => 'Tree in fog';

  @override
  String get verseVideoStyleValley => 'Green valley';

  @override
  String get verseVideoStyleSunset => 'Sunset';

  @override
  String get verseVideoStyleDunes => 'Dunes';

  @override
  String get verseVideoStyleWaves => 'Waves';

  @override
  String get verseVideoStyleForest => 'Forest';

  @override
  String get verseVideoStylePeaks => 'Snow peaks';

  @override
  String get verseVideoStyleMeadow => 'Evening flowers';

  @override
  String get verseVideoStyleWaterfall => 'Waterfall';

  @override
  String get verseVideoStylePalms => 'Palms';

  @override
  String get verseVideoStyleStars => 'Stars';

  @override
  String get verseVideoStyleSea => 'Sea';

  @override
  String get verseVideoStyleWindow => 'Lattice window';

  @override
  String get verseVideoStyleRosette => 'Tilework';

  @override
  String get verseVideoStyleDay => 'A whole day';

  @override
  String get verseVideoStyleAurora => 'Aurora';

  @override
  String get verseVideoStyleLanterns => 'Lanterns';

  @override
  String get verseVideoStyleRain => 'Rain';

  @override
  String get verseVideoStyleMoon => 'Moon';

  @override
  String get verseVideoStyleSilk => 'Silk';

  @override
  String get verseVideoStyleGoldDust => 'Gold dust';

  @override
  String get verseVideoStyleRipples => 'Ripples';

  @override
  String get verseVideoStyleJourney => 'Word journey';

  @override
  String get verseVideoStyleManuscript => 'Manuscript';

  @override
  String get verseVideoStyleGoldLeaf => 'Gold leaf';

  @override
  String get verseVideoStyleOneWord => 'Word by word';

  @override
  String get verseVideoStyleCarved => 'Carved stone';

  @override
  String get verseVideoStyleNightInk => 'Night ink';

  @override
  String get verseVideoStyleBlossom => 'Blossom';

  @override
  String get verseVideoStyleAutumn => 'Autumn';

  @override
  String get verseVideoStyleLavender => 'Lavender';

  @override
  String get verseVideoStyleSnowfield => 'Snowfield';

  @override
  String get verseVideoStyleOasis => 'Oasis';

  @override
  String get verseVideoStyleCloudSea => 'Sea of clouds';

  @override
  String get verseVideoStyleMoonSea => 'Moonlit sea';

  @override
  String get verseVideoStyleOlives => 'Olive grove';

  @override
  String get verseVideoStyleDuskDome => 'Dome at dusk';

  @override
  String get verseVideoStyleCourtyard => 'Courtyard';

  @override
  String get verseVideoStyleSunbeams => 'Sunbeams';

  @override
  String get verseVideoStyleWhiteMosque => 'White mosque';

  @override
  String get verseVideoStyleArches => 'Arches';

  @override
  String get verseVideoStyleDoorway => 'Dawn doorway';

  @override
  String get verseVideoStyleLamps => 'Lamps';

  @override
  String get verseVideoStyleDesertMosque => 'Desert mosque';

  @override
  String get verseVideoStyleClouds => 'Clouds';

  @override
  String get verseVideoStyleFireflies => 'Fireflies';

  @override
  String get verseVideoStyleSnow => 'Snow';

  @override
  String get verseVideoStylePetals => 'Petals';

  @override
  String get verseVideoStyleSkyLanterns => 'Sky lanterns';

  @override
  String get verseVideoStyleGalaxy => 'Galaxy';

  @override
  String get verseVideoStyleGlass => 'Stained glass';

  @override
  String get verseVideoStyleGradient => 'Flowing colours';

  @override
  String get verseVideoStyleMinimal => 'Quiet white';

  @override
  String get verseVideoStyleNeon => 'Neon';

  @override
  String get verseVideoStyleEmerald => 'Green cover';

  @override
  String get verseVideoStyleSand => 'Written in sand';

  @override
  String get verseVideoMosques => 'Mosques';

  @override
  String get verseVideoAll => 'All styles';

  @override
  String get shareCardFailed =>
      'The image could not be made or shared. Try again.';

  @override
  String get quranFilterHint => 'Find a sura by name or number';

  @override
  String get quranFilterNone => 'No sura matches.';

  @override
  String get quranSearchPrompt => 'Type a word to search the verses.';

  @override
  String get appName => 'Sakina';

  @override
  String countdownIn(String time) {
    return 'in $time';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String durationJoin(String hours, String minutes) {
    return '$hours and $minutes';
  }

  @override
  String get durationUnderAMinute => 'less than a minute';

  @override
  String get remindersMore => 'More reminders';

  @override
  String get statusOn => 'On';

  @override
  String get statusOff => 'Off';

  @override
  String get salawatTitle => 'Salawat reminders';

  @override
  String get salawatSwitch => 'Send reminders';

  @override
  String get salawatIntro =>
      'Regular reminders during the day, on your phone\'s clock.';

  @override
  String get salawatPreview => 'The reminder reads';

  @override
  String get salawatInterval => 'How often';

  @override
  String salawatEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get salawatWindow => 'Between';

  @override
  String get timeFrom => 'From';

  @override
  String get timeTo => 'To';

  @override
  String get salawatSound => 'Sound';

  @override
  String get salawatLeadNone => 'No earlier reminder';

  @override
  String get windowInvalid => 'The end must be after the start.';

  @override
  String get quietTitle => 'Quiet hours';

  @override
  String get quietSwitch => 'Use quiet hours';

  @override
  String get quietIntro =>
      'Salawat reminders are not sent in quiet hours. Prayer reminders always arrive.';

  @override
  String get quietPrayersSilent =>
      'Prayer reminders arrive silently in quiet hours';

  @override
  String quietHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count salawat reminders in the next 2 days fall in quiet hours and will not be sent.',
      one:
          '1 salawat reminder in the next 2 days falls in quiet hours and will not be sent.',
      zero: 'Nothing is held back in the next 2 days.',
    );
    return '$_temp0';
  }

  @override
  String get dailyHadithHeading => 'Hadith of the day';

  @override
  String dailyHadithFrom(String category) {
    return 'From: $category';
  }

  @override
  String get dailyHadithUnavailable =>
      'Today\'s hadith cannot be shown right now.';

  @override
  String get dailyHadithRemember => 'Choose from the categories I open';

  @override
  String get dailyHadithRememberHint =>
      'Otherwise it is chosen from all the main categories. This list stays on your phone.';

  @override
  String widgetPrayerIn(String prayer) {
    return '$prayer in';
  }

  @override
  String get widgetIftarIn => 'Iftar in';

  @override
  String get widgetSuhoorEndsIn => 'Suhoor ends in';

  @override
  String get widgetIftarNow => 'Time for iftar';

  @override
  String get widgetRamadanIn => 'Ramadan in';

  @override
  String widgetDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get widgetEid => 'Eid Mubarak';

  @override
  String widgetRamadanDay(int day) {
    return '$day Ramadan';
  }

  @override
  String get widgetThen => 'Then';

  @override
  String get remindersSoundAdhan => 'Adhan';

  @override
  String get remindersFullAdhan => 'Play the full adhan in the app';

  @override
  String get remindersFullAdhanHint =>
      'The notification\'s own sound is a short clip (capped at 30 seconds by iPhone). With this on, the full adhan plays in the app when it is open at the reminder\'s time, or when you tap the notification.';

  @override
  String get adhanTitle => 'Adhan sound';

  @override
  String get adhanIntro =>
      'Choose a recording of the adhan for the reminder at each prayer time. It is downloaded only when you ask, and it stays on your phone.';

  @override
  String get adhanPrayerOnly =>
      'It plays only for the reminder at the prayer time: not for early reminders, sunrise or salawat.';

  @override
  String adhanSize(String mb) {
    return '$mb MB';
  }

  @override
  String adhanDownload(String size) {
    return 'Download ($size)';
  }

  @override
  String get adhanDownloading => 'Downloading…';

  @override
  String get adhanUse => 'Use this adhan';

  @override
  String get adhanInUse => 'In use';

  @override
  String get adhanDelete => 'Delete the file';

  @override
  String get adhanFailedNetwork =>
      'Could not download. Check your connection and try again.';

  @override
  String get adhanFailedFile =>
      'The file was not a valid recording, so it was not kept.';

  @override
  String get adhanUnsupported =>
      'This phone could not use the recording as a notification sound.';

  @override
  String get adhanNoReminderSound =>
      'This phone can download a recording and play it here, but cannot use it as the sound of a prayer reminder.';

  @override
  String get adhanBrowseTile => 'Adhan recordings';

  @override
  String get adhanPlay => 'Play';

  @override
  String get adhanStop => 'Stop';

  @override
  String get adhanVolume => 'Volume';

  @override
  String adhanSourceLine(String source) {
    return 'Recordings: $source. Their rights belong to their publishers.';
  }

  @override
  String adhanTestHint(String test) {
    return 'To hear it, go back and tap “$test”.';
  }

  @override
  String get adhanChooseTile => 'Choose an adhan';

  @override
  String get adhanNoneChosen => 'None chosen';

  @override
  String get wakeUpHeading => 'Wake-up before Fajr';

  @override
  String get wakeUpSwitch => 'Wake me before Fajr';

  @override
  String get wakeUpHint =>
      'Plays a recording at the time you choose, so that you can be awake before the adhan. It plays even when reminders are silent.';

  @override
  String wakeUpBefore(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes before Fajr',
      one: '1 minute before Fajr',
    );
    return '$_temp0';
  }

  @override
  String wakeUpExactHint(String setting) {
    return 'For an alarm on the minute, switch on “$setting” above.';
  }

  @override
  String get wakeUpChannel => 'Wake-up before Fajr';

  @override
  String get remindersNearHint =>
      'An early reminder says that the prayer is near, in a short recording.';

  @override
  String get settingsLanguageHeading => 'Language and numbers';

  @override
  String get settingsMushafHeading => 'Mushaf';

  @override
  String get settingsStorageHeading => 'Kept on this phone';

  @override
  String onboardingWelcome(String appName) {
    return 'Welcome to $appName';
  }

  @override
  String get onboardingWelcomeLine =>
      'Your prayer times, adhkar and a hadith a day, in one place.';

  @override
  String onboardingStep(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get onboardingPlaceTitle => 'Where do you pray?';

  @override
  String get onboardingPlaceBody =>
      'We use your location to work out accurate prayer times and the qibla where you are. It is read when you open the app, so it stays right when you travel. It stays on your phone and is never sent anywhere. Or choose your city yourself.';

  @override
  String get onboardingRemindersTitle => 'Never miss a prayer';

  @override
  String onboardingRemindersBody(String place) {
    return 'We\'ll remind you as each prayer begins in $place. That\'s why we ask to send you notifications, and you\'ll only get what you choose here.';
  }

  @override
  String get onboardingRemindersBodyHere =>
      'We\'ll remind you as each prayer begins where you are. That\'s why we ask to send you notifications, and you\'ll only get what you choose here.';

  @override
  String get onboardingTodayTimes => 'Today\'s times';

  @override
  String get onboardingAdhan => 'The adhan at prayer time';

  @override
  String onboardingAdhanHint(String name) {
    return 'A short adhan by $name. Change it any time in Reminders.';
  }

  @override
  String get onboardingSalawat => 'Salawat on the Prophet ﷺ';

  @override
  String get onboardingSalawatHint =>
      'A gentle reminder every two hours during the day.';

  @override
  String get onboardingExactHint =>
      'So each reminder arrives on the minute. Android will open its “Alarms & reminders” page for you to allow it.';

  @override
  String get onboardingTurnOn => 'Turn on reminders';

  @override
  String onboardingRefused(String prayerTab, String reminders) {
    return 'Notifications weren\'t allowed, so reminders won\'t arrive. You can turn them on later from “$prayerTab”, then “$reminders”.';
  }

  @override
  String get ramadanPrepTitle => 'Ramadan preparation';

  @override
  String get imsakiyaTitle => 'Imsakiya';

  @override
  String get qadaTitle => 'Make-up fasts';

  @override
  String get ramadanBagTitle => 'Ramadan bag';

  @override
  String get qadaEmptyTitle => 'Not set yet';

  @override
  String get qadaEmptyBody =>
      'If you have days of Ramadan to make up, enter them here and we\'ll count them with you, one day at a time.';

  @override
  String get qadaHowMany => 'How many days do you owe?';

  @override
  String get qadaOther => 'Other';

  @override
  String get qadaNotSure =>
      'Not sure? Pick an estimate; you can change it later.';

  @override
  String qadaSaveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Save $_temp0';
  }

  @override
  String get qadaNothingOwed => 'I owe nothing · hide this';

  @override
  String get qadaOwedLabel => 'You still owe';

  @override
  String qadaDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String qadaProgress(int done, int total) {
    return '$done of $total made up';
  }

  @override
  String get qadaMarkToday => 'I fasted a make-up day today';

  @override
  String get qadaMarkedToday => 'Logged for today';

  @override
  String get qadaUndo => 'Logged by mistake? Remove a day';

  @override
  String qadaAdvice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'Take your time. It is best to finish before next Ramadan, which is $days days away.',
      one:
          'Take your time. It is best to finish before next Ramadan, which is 1 day away.',
    );
    return '$_temp0';
  }

  @override
  String get qadaTotalTitle => 'Days you owed';

  @override
  String get qadaTotalHint =>
      'If you remember a different number, change it here.';

  @override
  String get qadaIncrease => 'One more day owed';

  @override
  String get qadaDecrease => 'One fewer day owed';

  @override
  String get qadaRecentTitle => 'Latest days logged';

  @override
  String get qadaFinished => 'You have made up all your days';

  @override
  String get qadaOtherTitle => 'Number of days';

  @override
  String get qadaSaveFailed => 'Couldn\'t save. Please try again.';

  @override
  String get qadaUnavailable =>
      'The make-up fasts counter isn\'t available right now.';

  @override
  String get greetingTitle => 'Greeting cards';

  @override
  String get greetingHubHint => 'A card with your name for family and friends.';

  @override
  String get greetingEntryRamadan => 'Send a Ramadan greeting';

  @override
  String get greetingEntryEid => 'Send an Eid greeting';

  @override
  String get greetingEntryHint => 'Pick a card, add your name and share it.';

  @override
  String get greetingRamadanKareem => 'Ramadan Kareem';

  @override
  String get greetingRamadanMubarak => 'Ramadan Mubarak';

  @override
  String get greetingEveryYear => 'Happy Ramadan';

  @override
  String get greetingEidMubarak => 'Eid Mubarak';

  @override
  String get greetingEidSaid => 'Happy Eid';

  @override
  String get greetingLineRamadan => 'Best wishes to you and yours';

  @override
  String get greetingLineEid => 'Best wishes to you and yours';

  @override
  String greetingTo(String name) {
    return 'To $name';
  }

  @override
  String greetingFrom(String name) {
    return 'From $name';
  }

  @override
  String get greetingToHint => 'To (optional)';

  @override
  String get greetingFromHint => 'Your name';

  @override
  String get greetingStory => 'Story';

  @override
  String get greetingPost => 'Post';

  @override
  String get greetingShare => 'Share';

  @override
  String greetingDesignLabel(String design, String words) {
    return 'Card design: $design, $words';
  }

  @override
  String get greetingDesignLanterns => 'Lanterns';

  @override
  String get greetingDesignArches => 'Dawn arches';

  @override
  String get greetingDesignTent => 'Tent appliqué';

  @override
  String get greetingDesignCrescent => 'Golden crescent';

  @override
  String get greetingDesignGlass => 'Stained glass';

  @override
  String get greetingDesignSunset => 'City sunset';

  @override
  String get greetingDesignIvory => 'Gold lines';

  @override
  String get greetingDesignLight => 'Ring of light';

  @override
  String get ramadanLightsTitle => 'Ramadan decorations';

  @override
  String get ramadanLightsHint =>
      'Lanterns and lights on Home, from before Ramadan until Eid.';

  @override
  String get ramadanStartTitle => 'Your first day of Ramadan?';

  @override
  String get ramadanStartHint => 'The day can differ from country to country.';

  @override
  String get ramadanStartConfirm => 'Confirm';

  @override
  String ramadanStartSaved(String day) {
    return 'Ramadan starts on $day. You can change it in the Hijri date settings.';
  }

  @override
  String get ramadanRemindersTitle => 'Ramadan reminders';

  @override
  String get ramadanIftarSwitch => 'Before iftar';

  @override
  String ramadanIftarHint(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes before Maghrib',
      one: '1 minute before Maghrib',
    );
    return '$_temp0';
  }

  @override
  String get ramadanSuhoorSwitch => 'Before suhoor ends';

  @override
  String get ramadanSuhoorHint => 'At the time you choose before Fajr';

  @override
  String get ramadanRemindersFooter =>
      'Only on the days of Ramadan, by the times of your place.';

  @override
  String ramadanExactHint(String setting) {
    return 'A reminder may come a little late. To get it on the minute, switch on “$setting” on the Reminders page.';
  }

  @override
  String get qadaReminderTitle => 'A gentle reminder';

  @override
  String get qadaReminderBody => 'Open the app to update your counter.';

  @override
  String get qadaReminderSwitch => 'Remind me (optional)';

  @override
  String get qadaReminderHint =>
      'One quiet reminder a week, on Friday at 5 pm. It never mentions what the counter is for.';

  @override
  String get qadaReminderProblem =>
      'The reminder couldn\'t be switched on. Check that notifications are allowed for the app.';

  @override
  String qadaDayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String imsakiyaHeading(String year) {
    return 'Ramadan $year AH';
  }

  @override
  String get imsakiyaApprox => 'Approximate times';

  @override
  String get imsakiyaColDay => 'Ramadan';

  @override
  String get imsakiyaColDate => 'Date';

  @override
  String get imsakiyaColFajr => 'Fajr';

  @override
  String get imsakiyaColFajrSub => 'Last suhoor';

  @override
  String get imsakiyaColMaghrib => 'Maghrib';

  @override
  String get imsakiyaColMaghribSub => 'Iftar';

  @override
  String get imsakiyaShare => 'Share as image';

  @override
  String get imsakiyaFooter =>
      'Times are approximate. Check your city\'s times.';

  @override
  String get imsakiyaNeedsPlace =>
      'Set your city in the prayer times section first, then the table is worked out on your device.';

  @override
  String get imsakiyaUnavailable =>
      'The table could not be worked out for this place or year.';

  @override
  String get imsakiyaShareFailed => 'Could not share the image. Try again.';

  @override
  String get imsakiyaCurrentLocation => 'Current location';

  @override
  String get bagPickerTitle => 'What will you put in your bag?';

  @override
  String get bagPickerBody =>
      'Choose from one to three habits. The bag fills as you do them.';

  @override
  String get bagHabitWird => 'A daily portion of the Quran';

  @override
  String get bagHabitWirdHint => 'Tick it when you have read your portion';

  @override
  String get bagHabitPrayers => 'The five prayers';

  @override
  String get bagHabitPrayersHint => 'Recorded from the prayer page';

  @override
  String get bagHabitAdhkar => 'Morning and evening adhkar';

  @override
  String get bagHabitAdhkarHint => 'Tick it when you have read them';

  @override
  String bagStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Start · $count habits',
      one: 'Start · 1 habit',
    );
    return '$_temp0';
  }

  @override
  String bagSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save · $count habits',
      one: 'Save · 1 habit',
    );
    return '$_temp0';
  }

  @override
  String bagFilled(int percent) {
    return 'The bag is $percent% full';
  }

  @override
  String bagDaysToRamadan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to Ramadan',
      one: '1 day to Ramadan',
    );
    return '$_temp0';
  }

  @override
  String get bagStreakLabel => 'in a row';

  @override
  String get bagToday => 'Today';

  @override
  String get bagOneTapEach => 'One tap for each habit';

  @override
  String get bagDone => 'Done';

  @override
  String get bagTapWhenDone => 'Tap when you are done';

  @override
  String bagPrayersSoFar(int count) {
    return '$count of 5 so far';
  }

  @override
  String get bagPrayersAll => 'All five are recorded';

  @override
  String get bagGentle =>
      'Missed a day? It is fine. What is in the bag is not lost.';

  @override
  String get bagEdit => 'Change habits';

  @override
  String get bagSaveFailed => 'Could not save. Try again.';

  @override
  String get bagUnavailable => 'The bag could not be opened right now.';

  @override
  String get hubSubtitle => 'Everything here is optional. Take what suits you.';

  @override
  String hubDaysIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ramadan in $count days',
      one: 'Ramadan in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get hubChipActive => 'Active';

  @override
  String get hubChipStart => 'Start';

  @override
  String get hubChipReady => 'Ready';

  @override
  String get hubChipDone => 'Done';

  @override
  String get hubBagIdle => 'Pick a few small habits';

  @override
  String get hubQadaIdle => 'Log your make-up days';

  @override
  String get homeBadge => 'New · Ramadan preparation';

  @override
  String get homeTagline =>
      'Three small habits from now, so you arrive at Ramadan ready.';

  @override
  String get homeCta => 'Prepare your bag';

  @override
  String get khatmaTitle => 'Khatma';

  @override
  String get khatmaStart => 'Start a khatma';

  @override
  String get khatmaStartHint =>
      'Choose how long, and we divide the pages over the days';

  @override
  String get khatmaNew => 'New khatma';

  @override
  String get khatmaList => 'Khatmas';

  @override
  String get khatmaName => 'Name';

  @override
  String get khatmaNameHint => 'Name your khatma';

  @override
  String get khatmaNameRamadan => 'Ramadan khatma';

  @override
  String get khatmaNameMine => 'My khatma';

  @override
  String get khatmaNameFamily => 'Family khatma';

  @override
  String get khatmaDailyWird => 'Your daily wird';

  @override
  String khatmaPageUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pages a day',
      one: 'page a day',
    );
    return '$_temp0';
  }

  @override
  String khatmaPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String khatmaAboutJuz(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count juz',
      one: 'about a juz',
    );
    return '$_temp0';
  }

  @override
  String get khatmaPlanRamadan => 'Ramadan';

  @override
  String get khatmaPlanTwice => 'Twice in Ramadan';

  @override
  String get khatmaPlanOther => 'Other';

  @override
  String get khatmaWhen => 'Dates';

  @override
  String get khatmaStarts => 'Starts';

  @override
  String get khatmaEnds => 'Ends';

  @override
  String khatmaDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String khatmaInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in 1 day',
      zero: 'last day',
    );
    return '$_temp0';
  }

  @override
  String get khatmaFrom => 'Starting from';

  @override
  String get khatmaFromStart => 'Al-Fatihah';

  @override
  String get khatmaFromLast => 'Where I stopped';

  @override
  String khatmaPageAt(int page) {
    return 'p. $page';
  }

  @override
  String get khatmaByPrayer => 'Divide it over the prayers';

  @override
  String khatmaAfterPrayer(String pages) {
    return '$pages after each prayer';
  }

  @override
  String get khatmaToday => 'Today\'s wird';

  @override
  String khatmaReadOf(int read, int total) {
    return '$read of $total';
  }

  @override
  String khatmaJuzOf(int count) {
    return '$count of 30 juz';
  }

  @override
  String khatmaContinue(int page) {
    return 'Continue · p. $page';
  }

  @override
  String get khatmaContinueShort => 'Continue reading';

  @override
  String khatmaStartsWhen(String when) {
    return 'Starts $when';
  }

  @override
  String get khatmaWirdDone => 'Today\'s wird is done';

  @override
  String get khatmaOthers => 'Other khatmas';

  @override
  String get khatmaOngoing => 'Ongoing';

  @override
  String get khatmaCompleted => 'Completed';

  @override
  String get khatmaActive => 'Active';

  @override
  String get khatmaListFooter =>
      'The active one shows on Home. You can keep 5 going at once.';

  @override
  String get khatmaNoneCompleted => 'No khatma completed yet';

  @override
  String get khatmaMakeActive => 'Make active';

  @override
  String get khatmaOptions => 'Khatma options';

  @override
  String get khatmaRename => 'Rename';

  @override
  String get khatmaChangeEnd => 'Change the end date';

  @override
  String get khatmaReached => 'I am at page…';

  @override
  String get khatmaReachedHint => 'Every page up to this one counts as read';

  @override
  String get khatmaPageRange => 'Enter a number from 1 to 604';

  @override
  String get khatmaDelete => 'Delete khatma';

  @override
  String khatmaDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get khatmaDeleteBody =>
      'Your progress in it is deleted. This cannot be undone.';

  @override
  String get khatmaSave => 'Save';

  @override
  String khatmaMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You missed $count days',
      one: 'You missed a day',
    );
    return '$_temp0';
  }

  @override
  String get khatmaOverdue => 'The end date has passed with pages left';

  @override
  String get khatmaAdjustTitle => 'Adjust your wird?';

  @override
  String get khatmaAdjustBody => 'That\'s fine. Choose what suits you.';

  @override
  String get khatmaSpread => 'Spread the rest over the days left';

  @override
  String khatmaSpreadHint(String pages) {
    return '$pages a day · same end date';
  }

  @override
  String khatmaExtend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Extend by $count days',
      one: 'Extend by a day',
    );
    return '$_temp0';
  }

  @override
  String khatmaExtendHint(String pages) {
    return '$pages a day';
  }

  @override
  String get khatmaDone => 'Khatma complete';

  @override
  String khatmaTook(String days) {
    return 'In $days';
  }

  @override
  String get khatmaBackHome => 'Back to Home';

  @override
  String get khatmaLimit =>
      'You can keep 5 khatmas going at once. Finish or delete one first.';

  @override
  String get khatmaSaveFailed => 'Could not save. Please try again.';

  @override
  String get khatmaUnavailable => 'Your khatmas could not be opened right now.';

  @override
  String get khatmaWeekLetters => 'S,S,M,T,W,T,F';

  @override
  String khatmaLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages left',
      one: '1 page left',
    );
    return '$_temp0';
  }

  @override
  String khatmaYourPlace(int page) {
    return 'Your wird is at p. $page';
  }

  @override
  String get khatmaReachedHere => 'I have read up to here';

  @override
  String khatmaGoToPlace(int page) {
    return 'Go to p. $page';
  }

  @override
  String get khatmaFocus => 'Read without buttons';

  @override
  String get khatmaShowBar => 'Show the buttons';

  @override
  String get khatmaOk => 'Done';

  @override
  String get khatmaAnas =>
      'Thabit said: When Anas completed the Quran, he would gather his children and his household and supplicate for them.';

  @override
  String get khatmaAnasSource =>
      'Al-Darimi (3517), a report of what Anas ibn Malik, may Allah be pleased with him, did. Graded authentic by Ibn Hajar.';

  @override
  String khatmaJumpTitle(int page) {
    return 'Reached p. $page?';
  }

  @override
  String khatmaJumpBody(String pages) {
    return 'This adds $pages to what you read today.';
  }

  @override
  String get khatmaJumpEnds =>
      'It completes the khatma, which cannot be undone.';

  @override
  String get khatmaJumpYes => 'Yes, add them';

  @override
  String get khatmaGo => 'Continue';
}
