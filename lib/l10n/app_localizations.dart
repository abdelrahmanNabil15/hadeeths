import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// App name shown in the home app bar and the task switcher.
  ///
  /// In ar, this message translates to:
  /// **'الأحاديث النبوية'**
  String get appTitle;

  /// No description provided for @homeIntro.
  ///
  /// In ar, this message translates to:
  /// **'تصفّح الأحاديث حسب التصنيف، أو ابحث بكلمة.'**
  String get homeIntro;

  /// No description provided for @mainCategories.
  ///
  /// In ar, this message translates to:
  /// **'التصنيفات الرئيسية'**
  String get mainCategories;

  /// No description provided for @noCategories.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تصنيفات'**
  String get noCategories;

  /// No description provided for @categoryUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'هذا التصنيف غير متوفر'**
  String get categoryUnavailable;

  /// No description provided for @allHadithsInCategory.
  ///
  /// In ar, this message translates to:
  /// **'جميع الأحاديث في هذا التصنيف'**
  String get allHadithsInCategory;

  /// Screen-reader label of a tile: the title and the number of hadiths.
  ///
  /// In ar, this message translates to:
  /// **'{title}، {count}'**
  String tileSemantics(String title, String count);

  /// No description provided for @noHadithsInCategory.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أحاديث في هذا التصنيف'**
  String get noHadithsInCategory;

  /// No description provided for @errorNoConnection.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get errorNoConnection;

  /// No description provided for @errorTimeout.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مهلة الاتصال بالخادم'**
  String get errorTimeout;

  /// No description provided for @errorServer.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ في الخادم، حاول مرة أخرى لاحقًا'**
  String get errorServer;

  /// No description provided for @errorNotFound.
  ///
  /// In ar, this message translates to:
  /// **'هذا المحتوى غير متوفر'**
  String get errorNotFound;

  /// No description provided for @errorParse.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر قراءة البيانات المستلمة'**
  String get errorParse;

  /// No description provided for @errorUnexpected.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع'**
  String get errorUnexpected;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل'**
  String get loading;

  /// No description provided for @shareHadith.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الحديث'**
  String get shareHadith;

  /// No description provided for @share.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get share;

  /// No description provided for @explanation.
  ///
  /// In ar, this message translates to:
  /// **'الشرح'**
  String get explanation;

  /// No description provided for @benefits.
  ///
  /// In ar, this message translates to:
  /// **'الفوائد'**
  String get benefits;

  /// No description provided for @wordMeanings.
  ///
  /// In ar, this message translates to:
  /// **'معاني الكلمات'**
  String get wordMeanings;

  /// No description provided for @sources.
  ///
  /// In ar, this message translates to:
  /// **'المصادر'**
  String get sources;

  /// Credit line the HadeethEnc terms require next to its content. Keep the site name unchanged.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: HadeethEnc.com'**
  String get sourceCredit;

  /// No description provided for @searchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث في الأحاديث'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get searchClear;

  /// No description provided for @searchPrompt.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة أو عبارة للبحث في نصوص الأحاديث.'**
  String get searchPrompt;

  /// No description provided for @searchTooShort.
  ///
  /// In ar, this message translates to:
  /// **'اكتب {min} أحرف على الأقل.'**
  String searchTooShort(int min);

  /// No description provided for @searchNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نتائج لـ «{query}»'**
  String searchNoResults(String query);

  /// No description provided for @searchTruncated.
  ///
  /// In ar, this message translates to:
  /// **'تُعرض أول {count} نتيجة فقط. حدّد بحثك للحصول على نتائج أدق.'**
  String searchTruncated(int count);

  /// No description provided for @searchResultCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} نتيجة'**
  String searchResultCount(int count);

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In ar, this message translates to:
  /// **'لغة الجهاز'**
  String get languageSystem;

  /// No description provided for @languageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @theme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'حسب الجهاز'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @textSize.
  ///
  /// In ar, this message translates to:
  /// **'حجم النص'**
  String get textSize;

  /// No description provided for @textSizeSmaller.
  ///
  /// In ar, this message translates to:
  /// **'تصغير النص'**
  String get textSizeSmaller;

  /// No description provided for @textSizeLarger.
  ///
  /// In ar, this message translates to:
  /// **'تكبير النص'**
  String get textSizeLarger;

  /// No description provided for @textSizeSample.
  ///
  /// In ar, this message translates to:
  /// **'عَنْ أَبِي هُرَيْرَةَ رَضِيَ اللهُ عَنْهُ'**
  String get textSizeSample;

  /// No description provided for @aboutTitle.
  ///
  /// In ar, this message translates to:
  /// **'المصادر والحقوق'**
  String get aboutTitle;

  /// No description provided for @aboutContentHeading.
  ///
  /// In ar, this message translates to:
  /// **'المحتوى'**
  String get aboutContentHeading;

  /// No description provided for @aboutContentBody.
  ///
  /// In ar, this message translates to:
  /// **'الأحاديث وشروحها وترجماتها من موقع HadeethEnc.com، وتُعرض كما نُشرت دون تعديل.'**
  String get aboutContentBody;

  /// No description provided for @aboutAdhkarBody.
  ///
  /// In ar, this message translates to:
  /// **'الأذكار من كتاب «حصن المسلم» لسعيد بن علي بن وهف القحطاني، بنصّها كما نُشرت، عن مجموعتَي بيانات مفتوحتين برخصة MIT: «Morning-And-Evening-Adhkar-DB» لأذكار الصباح والمساء مع تخريجها وفضلها وترجمتها، و«Islamic-Pro Azkar API» لأذكار بعد الصلاة والنوم والاستيقاظ. والذكر في السبحة (التسبيح والتحميد والتكبير والتهليل بعد الصلاة) من صحيح مسلم (٥٩٧).'**
  String get aboutAdhkarBody;

  /// No description provided for @aboutFontsHeading.
  ///
  /// In ar, this message translates to:
  /// **'الخطوط'**
  String get aboutFontsHeading;

  /// No description provided for @rateApp.
  ///
  /// In ar, this message translates to:
  /// **'قيّم سكينة'**
  String get rateApp;

  /// No description provided for @aboutFontsBody.
  ///
  /// In ar, this message translates to:
  /// **'خط Cairo وخط Amiri، برخصة SIL Open Font License 1.1.'**
  String get aboutFontsBody;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحديث مطلوب'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا الإصدار من سكينة مدعومًا. حدّث التطبيق من المتجر لتكمل استخدامه.'**
  String get updateRequiredBody;

  /// No description provided for @updateRequiredButton.
  ///
  /// In ar, this message translates to:
  /// **'حدّث الآن'**
  String get updateRequiredButton;

  /// No description provided for @aboutPrivacyHeading.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية'**
  String get aboutPrivacyHeading;

  /// No description provided for @aboutPrivacyBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يجمع التطبيق أي بيانات شخصية. يحتاج إلى الإنترنت لتحميل المحتوى، ويحفظ على جهازك نسخًا مما فتحته لتقرأه دون اتصال، ويمكنك إيقاف ذلك أو مسحه من الإعدادات.'**
  String get aboutPrivacyBody;

  /// No description provided for @offlineCopies.
  ///
  /// In ar, this message translates to:
  /// **'القراءة دون اتصال'**
  String get offlineCopies;

  /// No description provided for @offlineCopiesHint.
  ///
  /// In ar, this message translates to:
  /// **'احتفظ على هذا الجهاز بالأحاديث التي فتحتها لتقرأها دون إنترنت.'**
  String get offlineCopiesHint;

  /// No description provided for @clearSavedCopies.
  ///
  /// In ar, this message translates to:
  /// **'مسح النسخ المحفوظة'**
  String get clearSavedCopies;

  /// No description provided for @savedCopiesCleared.
  ///
  /// In ar, this message translates to:
  /// **'تم مسح النسخ المحفوظة'**
  String get savedCopiesCleared;

  /// No description provided for @digitsHeading.
  ///
  /// In ar, this message translates to:
  /// **'الأرقام'**
  String get digitsHeading;

  /// No description provided for @digitsAutomatic.
  ///
  /// In ar, this message translates to:
  /// **'حسب اللغة'**
  String get digitsAutomatic;

  /// No description provided for @digitsArabicIndic.
  ///
  /// In ar, this message translates to:
  /// **'الأرقام العربية الهندية (٠١٢٣)'**
  String get digitsArabicIndic;

  /// No description provided for @digitsWestern.
  ///
  /// In ar, this message translates to:
  /// **'الأرقام الغربية (0123)'**
  String get digitsWestern;

  /// No description provided for @ayahMarkerStyleHeading.
  ///
  /// In ar, this message translates to:
  /// **'علامة الآية'**
  String get ayahMarkerStyleHeading;

  /// No description provided for @ayahMarkerStyleRosette.
  ///
  /// In ar, this message translates to:
  /// **'الوردة الذهبية (الافتراضي)'**
  String get ayahMarkerStyleRosette;

  /// No description provided for @ayahMarkerStyleMushafGlyph.
  ///
  /// In ar, this message translates to:
  /// **'رسم مصحفي (أميري)'**
  String get ayahMarkerStyleMushafGlyph;

  /// No description provided for @ayahMarkerStyleScheherazadeColor.
  ///
  /// In ar, this message translates to:
  /// **'رسم مصحفي ملوّن (شهرزاد)'**
  String get ayahMarkerStyleScheherazadeColor;

  /// No description provided for @ayahMarkerStyleMushafFont.
  ///
  /// In ar, this message translates to:
  /// **'زخرفة مصحف المدينة (خط مجمع الملك فهد)'**
  String get ayahMarkerStyleMushafFont;

  /// No description provided for @mushafLayoutStyleHeading.
  ///
  /// In ar, this message translates to:
  /// **'تخطيط الصفحة'**
  String get mushafLayoutStyleHeading;

  /// No description provided for @mushafLayoutStyleMadinah15.
  ///
  /// In ar, this message translates to:
  /// **'١٥ سطرًا كمصحف المدينة (الافتراضي)'**
  String get mushafLayoutStyleMadinah15;

  /// No description provided for @mushafLayoutStyleFlowing.
  ///
  /// In ar, this message translates to:
  /// **'فقرة متصلة'**
  String get mushafLayoutStyleFlowing;

  /// No description provided for @surahHeaderStyleHeading.
  ///
  /// In ar, this message translates to:
  /// **'عنوان السورة (في الفقرة المتصلة)'**
  String get surahHeaderStyleHeading;

  /// No description provided for @surahHeaderStyleMadinah.
  ///
  /// In ar, this message translates to:
  /// **'زخرفة مصحف المدينة (الافتراضي)'**
  String get surahHeaderStyleMadinah;

  /// No description provided for @surahHeaderStyleBanner.
  ///
  /// In ar, this message translates to:
  /// **'لوحة بسيطة'**
  String get surahHeaderStyleBanner;

  /// No description provided for @navHadiths.
  ///
  /// In ar, this message translates to:
  /// **'الأحاديث'**
  String get navHadiths;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navQuran.
  ///
  /// In ar, this message translates to:
  /// **'المصحف'**
  String get navQuran;

  /// No description provided for @navPrayer.
  ///
  /// In ar, this message translates to:
  /// **'الصلاة'**
  String get navPrayer;

  /// No description provided for @navMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get navMore;

  /// No description provided for @adhkarTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأذكار'**
  String get adhkarTitle;

  /// No description provided for @moreAdhkarBlurb.
  ///
  /// In ar, this message translates to:
  /// **'الصباح والمساء والنوم وبعد الصلاة'**
  String get moreAdhkarBlurb;

  /// No description provided for @adhkarMorning.
  ///
  /// In ar, this message translates to:
  /// **'أذكار الصباح'**
  String get adhkarMorning;

  /// No description provided for @adhkarEvening.
  ///
  /// In ar, this message translates to:
  /// **'أذكار المساء'**
  String get adhkarEvening;

  /// No description provided for @adhkarAfterPrayer.
  ///
  /// In ar, this message translates to:
  /// **'أذكار بعد الصلاة'**
  String get adhkarAfterPrayer;

  /// No description provided for @adhkarSleep.
  ///
  /// In ar, this message translates to:
  /// **'أذكار النوم'**
  String get adhkarSleep;

  /// No description provided for @adhkarWaking.
  ///
  /// In ar, this message translates to:
  /// **'أذكار الاستيقاظ'**
  String get adhkarWaking;

  /// No description provided for @adhkarNow.
  ///
  /// In ar, this message translates to:
  /// **'وقتها الآن'**
  String get adhkarNow;

  /// No description provided for @adhkarAll.
  ///
  /// In ar, this message translates to:
  /// **'كل الأذكار'**
  String get adhkarAll;

  /// No description provided for @adhkarStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get adhkarStart;

  /// No description provided for @adhkarContinue.
  ///
  /// In ar, this message translates to:
  /// **'أكمل'**
  String get adhkarContinue;

  /// No description provided for @adhkarRestart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من جديد'**
  String get adhkarRestart;

  /// No description provided for @adhkarFinish.
  ///
  /// In ar, this message translates to:
  /// **'تمّ'**
  String get adhkarFinish;

  /// No description provided for @adhkarProgress.
  ///
  /// In ar, this message translates to:
  /// **'{done} من {total}'**
  String adhkarProgress(Object done, Object total);

  /// No description provided for @adhkarCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'التكرار {said} من {count}'**
  String adhkarCountLabel(Object count, Object said);

  /// No description provided for @adhkarTapHint.
  ///
  /// In ar, this message translates to:
  /// **'المس للعدّ'**
  String get adhkarTapHint;

  /// No description provided for @adhkarRepeat.
  ///
  /// In ar, this message translates to:
  /// **'التكرار: {count}'**
  String adhkarRepeat(Object count);

  /// No description provided for @adhkarVirtue.
  ///
  /// In ar, this message translates to:
  /// **'الفضل'**
  String get adhkarVirtue;

  /// No description provided for @adhkarReference.
  ///
  /// In ar, this message translates to:
  /// **'التخريج'**
  String get adhkarReference;

  /// No description provided for @adhkarDoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'أتممت {category}'**
  String adhkarDoneTitle(Object category);

  /// No description provided for @adhkarNext.
  ///
  /// In ar, this message translates to:
  /// **'الذكر التالي'**
  String get adhkarNext;

  /// No description provided for @adhkarPrevious.
  ///
  /// In ar, this message translates to:
  /// **'الذكر السابق'**
  String get adhkarPrevious;

  /// No description provided for @adhkarPosition.
  ///
  /// In ar, this message translates to:
  /// **'الذكر {index} من {total}'**
  String adhkarPosition(Object index, Object total);

  /// No description provided for @adhkarSource.
  ///
  /// In ar, this message translates to:
  /// **'المصدر: كتاب «حصن المسلم» لسعيد بن علي بن وهف القحطاني.'**
  String get adhkarSource;

  /// No description provided for @adhkarLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الأذكار.'**
  String get adhkarLoadFailed;

  /// No description provided for @adhkarRetry.
  ///
  /// In ar, this message translates to:
  /// **'حاول مرة أخرى'**
  String get adhkarRetry;

  /// No description provided for @moreToolsHeading.
  ///
  /// In ar, this message translates to:
  /// **'أدواتك'**
  String get moreToolsHeading;

  /// No description provided for @moreAppHeading.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق'**
  String get moreAppHeading;

  /// No description provided for @moreRamadanHeading.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get moreRamadanHeading;

  /// No description provided for @tipNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get tipNext;

  /// No description provided for @tipDone.
  ///
  /// In ar, this message translates to:
  /// **'فهمت'**
  String get tipDone;

  /// No description provided for @tipSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطّي'**
  String get tipSkip;

  /// No description provided for @tipKhatmaTitle.
  ///
  /// In ar, this message translates to:
  /// **'الختمة'**
  String get tipKhatmaTitle;

  /// No description provided for @tipKhatmaBody.
  ///
  /// In ar, this message translates to:
  /// **'حدّد المدة، ويحسب لك التطبيق ورد كل يوم.'**
  String get tipKhatmaBody;

  /// No description provided for @tipRecitationTitle.
  ///
  /// In ar, this message translates to:
  /// **'القرّاء والتحميل'**
  String get tipRecitationTitle;

  /// No description provided for @tipRecitationBody.
  ///
  /// In ar, this message translates to:
  /// **'اختر القارئ، وحمّل تلاوته لتسمعها بلا إنترنت.'**
  String get tipRecitationBody;

  /// No description provided for @tipRiwayatTitle.
  ///
  /// In ar, this message translates to:
  /// **'ورش وقالون'**
  String get tipRiwayatTitle;

  /// No description provided for @tipRiwayatBody.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الرواية من هنا. الكلمات الملوّنة هي مواضع الاختلاف عن حفص، والمسها لتسمع الفرق.'**
  String get tipRiwayatBody;

  /// No description provided for @tipShareTitle.
  ///
  /// In ar, this message translates to:
  /// **'شارك الآية صورة'**
  String get tipShareTitle;

  /// No description provided for @tipShareBody.
  ///
  /// In ar, this message translates to:
  /// **'اضغط مطوّلًا على الآية، ثم اختر «مشاركة الآيات».'**
  String get tipShareBody;

  /// No description provided for @tipQadaBody.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الأيام التي عليك، وعلّم كل يوم تصومه.'**
  String get tipQadaBody;

  /// No description provided for @tipGreetingsBody.
  ///
  /// In ar, this message translates to:
  /// **'اختر الشكل والعبارة، واكتب اسمك، ثم شارك الكارت.'**
  String get tipGreetingsBody;

  /// No description provided for @moreTasbeehBlurb.
  ///
  /// In ar, this message translates to:
  /// **'عُدّ بهدف أو بدون هدف'**
  String get moreTasbeehBlurb;

  /// No description provided for @moreTrackerBlurb.
  ///
  /// In ar, this message translates to:
  /// **'علّم صلوات اليوم'**
  String get moreTrackerBlurb;

  /// No description provided for @moreFavoritesBlurb.
  ///
  /// In ar, this message translates to:
  /// **'الأحاديث التي حفظتها'**
  String get moreFavoritesBlurb;

  /// No description provided for @navigationLabel.
  ///
  /// In ar, this message translates to:
  /// **'الأقسام الرئيسية'**
  String get navigationLabel;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريبًا'**
  String get comingSoon;

  /// No description provided for @comingSoonBody.
  ///
  /// In ar, this message translates to:
  /// **'هذا القسم قيد الإعداد وليس متاحًا بعد.'**
  String get comingSoonBody;

  /// No description provided for @prayerTimesTitle.
  ///
  /// In ar, this message translates to:
  /// **'مواقيت الصلاة'**
  String get prayerTimesTitle;

  /// No description provided for @prayerSetupTitle.
  ///
  /// In ar, this message translates to:
  /// **'حدّد موقعك'**
  String get prayerSetupTitle;

  /// No description provided for @prayerSetupBody.
  ///
  /// In ar, this message translates to:
  /// **'تعتمد مواقيت الصلاة على مكانك. اختر طريقة تحديده.'**
  String get prayerSetupBody;

  /// No description provided for @useMyLocation.
  ///
  /// In ar, this message translates to:
  /// **'استخدم موقعي'**
  String get useMyLocation;

  /// No description provided for @chooseCity.
  ///
  /// In ar, this message translates to:
  /// **'اختر مدينة'**
  String get chooseCity;

  /// No description provided for @locationExplainTitle.
  ///
  /// In ar, this message translates to:
  /// **'استخدام موقعك؟'**
  String get locationExplainTitle;

  /// No description provided for @locationExplainBody.
  ///
  /// In ar, this message translates to:
  /// **'يقرأ التطبيق موقعك الآن، ثم عند فتحه، لحساب مواقيت الصلاة في مكانك فقط. لا يُتتبَّع ولا يُشارك، ويُحفظ تقريبًا إلى نحو كيلومتر. يمكنك إيقاف التحديث من الإعدادات، أو اختيار مدينة بدلًا من ذلك.'**
  String get locationExplainBody;

  /// No description provided for @followPlaceTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الموقع تلقائيًا'**
  String get followPlaceTitle;

  /// No description provided for @followPlaceHint.
  ///
  /// In ar, this message translates to:
  /// **'عند فتح التطبيق، لتبقى المواقيت والقبلة صحيحة إذا سافرت.'**
  String get followPlaceHint;

  /// No description provided for @followPlaceAsk.
  ///
  /// In ar, this message translates to:
  /// **'هل نحدّث المواقيت إذا سافرت؟'**
  String get followPlaceAsk;

  /// No description provided for @followPlaceAskBody.
  ///
  /// In ar, this message translates to:
  /// **'يقرأ التطبيق موقعك عند فتحه فقط، ويحدّث المواقيت والقبلة إذا تغيّر مكانك. يبقى الموقع على هاتفك، ويمكنك إيقاف ذلك من الإعدادات.'**
  String get followPlaceAskBody;

  /// No description provided for @followPlaceYes.
  ///
  /// In ar, this message translates to:
  /// **'حدّثها تلقائيًا'**
  String get followPlaceYes;

  /// No description provided for @followPlaceNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، شكرًا'**
  String get followPlaceNo;

  /// No description provided for @placeUpdated.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث المواقيت حسب موقعك'**
  String get placeUpdated;

  /// No description provided for @continueAction.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueAction;

  /// No description provided for @notNow.
  ///
  /// In ar, this message translates to:
  /// **'ليس الآن'**
  String get notNow;

  /// No description provided for @locating.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحديد موقعك…'**
  String get locating;

  /// No description provided for @locationDenied.
  ///
  /// In ar, this message translates to:
  /// **'لم يُمنح إذن الموقع. يمكنك المحاولة مرة أخرى أو اختيار مدينة.'**
  String get locationDenied;

  /// No description provided for @locationNeedsSettings.
  ///
  /// In ar, this message translates to:
  /// **'إذن الموقع متوقف لهذا التطبيق. افتح الإعدادات للسماح به، أو اختر مدينة.'**
  String get locationNeedsSettings;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In ar, this message translates to:
  /// **'خدمة الموقع متوقفة على هذا الجهاز. شغّلها أو اختر مدينة.'**
  String get locationServiceDisabled;

  /// No description provided for @locationTimeout.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد موقعك في الوقت المناسب. حاول مرة أخرى أو اختر مدينة.'**
  String get locationTimeout;

  /// No description provided for @locationUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'موقعك غير متاح الآن. حاول مرة أخرى أو اختر مدينة.'**
  String get locationUnavailable;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get openSettings;

  /// No description provided for @cityPickerTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر مدينة'**
  String get cityPickerTitle;

  /// No description provided for @citySearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن مدينة'**
  String get citySearchHint;

  /// No description provided for @cityNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مدينة تطابق «{query}»'**
  String cityNoResults(String query);

  /// No description provided for @currentLocation.
  ///
  /// In ar, this message translates to:
  /// **'الموقع الحالي'**
  String get currentLocation;

  /// No description provided for @changeLocation.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الموقع'**
  String get changeLocation;

  /// No description provided for @nextPrayerLabel.
  ///
  /// In ar, this message translates to:
  /// **'الصلاة التالية'**
  String get nextPrayerLabel;

  /// No description provided for @prayerFajr.
  ///
  /// In ar, this message translates to:
  /// **'الفجر'**
  String get prayerFajr;

  /// No description provided for @prayerSunrise.
  ///
  /// In ar, this message translates to:
  /// **'الشروق'**
  String get prayerSunrise;

  /// No description provided for @prayerDhuhr.
  ///
  /// In ar, this message translates to:
  /// **'الظهر'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In ar, this message translates to:
  /// **'العصر'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In ar, this message translates to:
  /// **'المغرب'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In ar, this message translates to:
  /// **'العشاء'**
  String get prayerIsha;

  /// No description provided for @methodHeading.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الحساب'**
  String get methodHeading;

  /// No description provided for @methodEgyptian.
  ///
  /// In ar, this message translates to:
  /// **'الهيئة المصرية العامة للمساحة'**
  String get methodEgyptian;

  /// No description provided for @methodUmmAlQura.
  ///
  /// In ar, this message translates to:
  /// **'جامعة أم القرى، مكة المكرمة'**
  String get methodUmmAlQura;

  /// No description provided for @methodMuslimWorldLeague.
  ///
  /// In ar, this message translates to:
  /// **'رابطة العالم الإسلامي'**
  String get methodMuslimWorldLeague;

  /// No description provided for @methodKarachi.
  ///
  /// In ar, this message translates to:
  /// **'جامعة العلوم الإسلامية، كراتشي'**
  String get methodKarachi;

  /// No description provided for @methodNorthAmerica.
  ///
  /// In ar, this message translates to:
  /// **'الجمعية الإسلامية لأمريكا الشمالية'**
  String get methodNorthAmerica;

  /// No description provided for @methodAngles.
  ///
  /// In ar, this message translates to:
  /// **'الفجر {fajr}°، العشاء {isha}°'**
  String methodAngles(String fajr, String isha);

  /// No description provided for @methodInterval.
  ///
  /// In ar, this message translates to:
  /// **'الفجر {fajr}°، العشاء بعد المغرب بـ {minutes} دقيقة'**
  String methodInterval(String fajr, String minutes);

  /// No description provided for @methodAutoCountry.
  ///
  /// In ar, this message translates to:
  /// **'اختيرت تلقائيًا لبلدك'**
  String get methodAutoCountry;

  /// No description provided for @methodAutoGeneral.
  ///
  /// In ar, this message translates to:
  /// **'لا تتوفر بعدُ طريقة خاصة ببلدك، لذلك استُخدمت الطريقة العامة'**
  String get methodAutoGeneral;

  /// No description provided for @methodByYou.
  ///
  /// In ar, this message translates to:
  /// **'اخترتَها أنت'**
  String get methodByYou;

  /// No description provided for @prayerDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'المواقيت محسوبة وقد تختلف بضع دقائق عن مسجدك أو الجهة الرسمية في بلدك.'**
  String get prayerDisclaimer;

  /// No description provided for @calculationFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حساب المواقيت لهذا المكان.'**
  String get calculationFailed;

  /// No description provided for @aboutPlacesHeading.
  ///
  /// In ar, this message translates to:
  /// **'الأماكن'**
  String get aboutPlacesHeading;

  /// No description provided for @aboutPlacesBody.
  ///
  /// In ar, this message translates to:
  /// **'أسماء المدن ومواقعها ومناطقها الزمنية: GeoNames (geonames.org) برخصة CC BY 4.0. حدود الدول: Natural Earth (ملكية عامة). تُحسب مواقيت الصلاة على جهازك بمكتبة adhan_dart (رخصة MIT).'**
  String get aboutPlacesBody;

  /// No description provided for @aboutPrivacyLocation.
  ///
  /// In ar, this message translates to:
  /// **'إذا اخترت «استخدم موقعي» يُقرأ موقعك حينها، ثم عند فتح التطبيق ما دام التحديث التلقائي مفعّلًا، ولا يُقرأ والتطبيق مغلق. ويُحفظ على هذا الجهاز تقريبًا إلى نحو كيلومتر ولا يُرسَل إلى أي جهة. واختيار مدينة لا يحتاج إلى أي إذن.'**
  String get aboutPrivacyLocation;

  /// No description provided for @hijriHeading.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ الهجري'**
  String get hijriHeading;

  /// No description provided for @hijriReferenceUmmAlQura.
  ///
  /// In ar, this message translates to:
  /// **'أم القرى (السعودية)'**
  String get hijriReferenceUmmAlQura;

  /// No description provided for @hijriReferenceUmmAlQuraNote.
  ///
  /// In ar, this message translates to:
  /// **'التقويم الرسمي في السعودية، من جداول منشورة.'**
  String get hijriReferenceUmmAlQuraNote;

  /// No description provided for @hijriReferenceFcna.
  ///
  /// In ar, this message translates to:
  /// **'المجلس الفقهي لأمريكا الشمالية (حسابي)'**
  String get hijriReferenceFcna;

  /// No description provided for @hijriReferenceFcnaNote.
  ///
  /// In ar, this message translates to:
  /// **'محسوب من ولادة الهلال. لم يُتحقق منه بعدُ بجدول رسمي.'**
  String get hijriReferenceFcnaNote;

  /// No description provided for @hijriAdjustHeading.
  ///
  /// In ar, this message translates to:
  /// **'التصحيح بالأيام'**
  String get hijriAdjustHeading;

  /// No description provided for @hijriAdjustHint.
  ///
  /// In ar, this message translates to:
  /// **'استخدمه لمتابعة إعلان بلدك. قد يختلف التقويم المحسوب مسبقًا بيوم عن إعلان رؤية الهلال.'**
  String get hijriAdjustHint;

  /// No description provided for @hijriAdjustMinus2.
  ///
  /// In ar, this message translates to:
  /// **'قبل بيومين'**
  String get hijriAdjustMinus2;

  /// No description provided for @hijriAdjustMinus1.
  ///
  /// In ar, this message translates to:
  /// **'قبل بيوم'**
  String get hijriAdjustMinus1;

  /// No description provided for @hijriAdjustNone.
  ///
  /// In ar, this message translates to:
  /// **'بلا تصحيح'**
  String get hijriAdjustNone;

  /// No description provided for @hijriAdjustPlus1.
  ///
  /// In ar, this message translates to:
  /// **'بعد بيوم'**
  String get hijriAdjustPlus1;

  /// No description provided for @hijriAdjustPlus2.
  ///
  /// In ar, this message translates to:
  /// **'بعد يومين'**
  String get hijriAdjustPlus2;

  /// No description provided for @hijriYearSuffix.
  ///
  /// In ar, this message translates to:
  /// **'هـ'**
  String get hijriYearSuffix;

  /// No description provided for @hijriChangesAtMaghrib.
  ///
  /// In ar, this message translates to:
  /// **'يتغير التاريخ الهجري عند المغرب.'**
  String get hijriChangesAtMaghrib;

  /// No description provided for @hijriMonth1.
  ///
  /// In ar, this message translates to:
  /// **'محرم'**
  String get hijriMonth1;

  /// No description provided for @hijriMonth2.
  ///
  /// In ar, this message translates to:
  /// **'صفر'**
  String get hijriMonth2;

  /// No description provided for @hijriMonth3.
  ///
  /// In ar, this message translates to:
  /// **'ربيع الأول'**
  String get hijriMonth3;

  /// No description provided for @hijriMonth4.
  ///
  /// In ar, this message translates to:
  /// **'ربيع الآخر'**
  String get hijriMonth4;

  /// No description provided for @hijriMonth5.
  ///
  /// In ar, this message translates to:
  /// **'جمادى الأولى'**
  String get hijriMonth5;

  /// No description provided for @hijriMonth6.
  ///
  /// In ar, this message translates to:
  /// **'جمادى الآخرة'**
  String get hijriMonth6;

  /// No description provided for @hijriMonth7.
  ///
  /// In ar, this message translates to:
  /// **'رجب'**
  String get hijriMonth7;

  /// No description provided for @hijriMonth8.
  ///
  /// In ar, this message translates to:
  /// **'شعبان'**
  String get hijriMonth8;

  /// No description provided for @hijriMonth9.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get hijriMonth9;

  /// No description provided for @hijriMonth10.
  ///
  /// In ar, this message translates to:
  /// **'شوال'**
  String get hijriMonth10;

  /// No description provided for @hijriMonth11.
  ///
  /// In ar, this message translates to:
  /// **'ذو القعدة'**
  String get hijriMonth11;

  /// No description provided for @hijriMonth12.
  ///
  /// In ar, this message translates to:
  /// **'ذو الحجة'**
  String get hijriMonth12;

  /// No description provided for @gregMonth1.
  ///
  /// In ar, this message translates to:
  /// **'يناير'**
  String get gregMonth1;

  /// No description provided for @gregMonth2.
  ///
  /// In ar, this message translates to:
  /// **'فبراير'**
  String get gregMonth2;

  /// No description provided for @gregMonth3.
  ///
  /// In ar, this message translates to:
  /// **'مارس'**
  String get gregMonth3;

  /// No description provided for @gregMonth4.
  ///
  /// In ar, this message translates to:
  /// **'أبريل'**
  String get gregMonth4;

  /// No description provided for @gregMonth5.
  ///
  /// In ar, this message translates to:
  /// **'مايو'**
  String get gregMonth5;

  /// No description provided for @gregMonth6.
  ///
  /// In ar, this message translates to:
  /// **'يونيو'**
  String get gregMonth6;

  /// No description provided for @gregMonth7.
  ///
  /// In ar, this message translates to:
  /// **'يوليو'**
  String get gregMonth7;

  /// No description provided for @gregMonth8.
  ///
  /// In ar, this message translates to:
  /// **'أغسطس'**
  String get gregMonth8;

  /// No description provided for @gregMonth9.
  ///
  /// In ar, this message translates to:
  /// **'سبتمبر'**
  String get gregMonth9;

  /// No description provided for @gregMonth10.
  ///
  /// In ar, this message translates to:
  /// **'أكتوبر'**
  String get gregMonth10;

  /// No description provided for @gregMonth11.
  ///
  /// In ar, this message translates to:
  /// **'نوفمبر'**
  String get gregMonth11;

  /// No description provided for @gregMonth12.
  ///
  /// In ar, this message translates to:
  /// **'ديسمبر'**
  String get gregMonth12;

  /// No description provided for @weekday1.
  ///
  /// In ar, this message translates to:
  /// **'الاثنين'**
  String get weekday1;

  /// No description provided for @weekday2.
  ///
  /// In ar, this message translates to:
  /// **'الثلاثاء'**
  String get weekday2;

  /// No description provided for @weekday3.
  ///
  /// In ar, this message translates to:
  /// **'الأربعاء'**
  String get weekday3;

  /// No description provided for @weekday4.
  ///
  /// In ar, this message translates to:
  /// **'الخميس'**
  String get weekday4;

  /// No description provided for @weekday5.
  ///
  /// In ar, this message translates to:
  /// **'الجمعة'**
  String get weekday5;

  /// No description provided for @weekday6.
  ///
  /// In ar, this message translates to:
  /// **'السبت'**
  String get weekday6;

  /// No description provided for @weekday7.
  ///
  /// In ar, this message translates to:
  /// **'الأحد'**
  String get weekday7;

  /// No description provided for @qiblaHeading.
  ///
  /// In ar, this message translates to:
  /// **'القبلة'**
  String get qiblaHeading;

  /// No description provided for @qiblaBearing.
  ///
  /// In ar, this message translates to:
  /// **'{degrees}° من الشمال الحقيقي مع عقارب الساعة'**
  String qiblaBearing(String degrees);

  /// No description provided for @qiblaDistance.
  ///
  /// In ar, this message translates to:
  /// **'نحو {km} كم إلى الكعبة'**
  String qiblaDistance(String km);

  /// No description provided for @qiblaHere.
  ///
  /// In ar, this message translates to:
  /// **'أنت عند الكعبة.'**
  String get qiblaHere;

  /// No description provided for @qiblaNote.
  ///
  /// In ar, this message translates to:
  /// **'هذا هو الاتجاه على الخريطة (الشمال الحقيقي) وليس قراءة بوصلة. بوصلة الهاتف تشير إلى الشمال المغناطيسي، وقد يختلف عنه بعدة درجات أو أكثر بحسب مكانك.'**
  String get qiblaNote;

  /// No description provided for @qiblaDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الاتجاه والبوصلة'**
  String get qiblaDetails;

  /// No description provided for @qiblaNeedsPlace.
  ///
  /// In ar, this message translates to:
  /// **'حدّد موقعك أولًا لمعرفة اتجاه القبلة.'**
  String get qiblaNeedsPlace;

  /// No description provided for @compassN.
  ///
  /// In ar, this message translates to:
  /// **'الشمال'**
  String get compassN;

  /// No description provided for @compassNE.
  ///
  /// In ar, this message translates to:
  /// **'الشمال الشرقي'**
  String get compassNE;

  /// No description provided for @compassE.
  ///
  /// In ar, this message translates to:
  /// **'الشرق'**
  String get compassE;

  /// No description provided for @compassSE.
  ///
  /// In ar, this message translates to:
  /// **'الجنوب الشرقي'**
  String get compassSE;

  /// No description provided for @compassS.
  ///
  /// In ar, this message translates to:
  /// **'الجنوب'**
  String get compassS;

  /// No description provided for @compassSW.
  ///
  /// In ar, this message translates to:
  /// **'الجنوب الغربي'**
  String get compassSW;

  /// No description provided for @compassW.
  ///
  /// In ar, this message translates to:
  /// **'الغرب'**
  String get compassW;

  /// No description provided for @compassNW.
  ///
  /// In ar, this message translates to:
  /// **'الشمال الغربي'**
  String get compassNW;

  /// No description provided for @compassUse.
  ///
  /// In ar, this message translates to:
  /// **'استخدم البوصلة'**
  String get compassUse;

  /// No description provided for @compassStop.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف البوصلة'**
  String get compassStop;

  /// No description provided for @compassStarting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ قراءة البوصلة…'**
  String get compassStarting;

  /// No description provided for @compassUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'لا يتوفر في هذا الهاتف حسّاس بوصلة أو تعذّرت قراءته. يظل الاتجاه المعروض أعلاه صالحًا.'**
  String get compassUnavailable;

  /// No description provided for @compassModelExpired.
  ///
  /// In ar, this message translates to:
  /// **'بيانات التصحيح المغناطيسي قديمة. حدّث التطبيق لاستخدام البوصلة. يظل الاتجاه المعروض أعلاه صالحًا.'**
  String get compassModelExpired;

  /// No description provided for @compassInterference.
  ///
  /// In ar, this message translates to:
  /// **'حرّك الهاتف ببطء على شكل الرقم ٨ لضبط البوصلة. إن لم تنضبط فابتعد عن أي معدن أو مغناطيس أو انزع غطاء الهاتف.'**
  String get compassInterference;

  /// No description provided for @compassCalibrate.
  ///
  /// In ar, this message translates to:
  /// **'إذا اهتز السهم فحرّك الهاتف ببطء على شكل الرقم ٨.'**
  String get compassCalibrate;

  /// No description provided for @compassHoldFlat.
  ///
  /// In ar, this message translates to:
  /// **'أمسك الهاتف أفقيًا وحافته العلوية للأمام، أو رأسيًا وظهره للأمام.'**
  String get compassHoldFlat;

  /// No description provided for @compassTurnRight.
  ///
  /// In ar, this message translates to:
  /// **'استدر يمينًا {degrees}°'**
  String compassTurnRight(String degrees);

  /// No description provided for @compassTurnLeft.
  ///
  /// In ar, this message translates to:
  /// **'استدر يسارًا {degrees}°'**
  String compassTurnLeft(String degrees);

  /// No description provided for @compassAligned.
  ///
  /// In ar, this message translates to:
  /// **'أنت متجه نحو القبلة'**
  String get compassAligned;

  /// No description provided for @compassCorrection.
  ///
  /// In ar, this message translates to:
  /// **'التصحيح من الشمال المغناطيسي إلى الحقيقي: {degrees}°'**
  String compassCorrection(String degrees);

  /// No description provided for @compassPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'تستخدم البوصلة حسّاسات الحركة في الهاتف ما دامت قيد التشغيل فقط. لا يُخزَّن شيء ولا يُرسَل.'**
  String get compassPrivacy;

  /// No description provided for @compassUnreliable.
  ///
  /// In ar, this message translates to:
  /// **'البوصلة تحتاج إلى ضبط'**
  String get compassUnreliable;

  /// No description provided for @reminderNow.
  ///
  /// In ar, this message translates to:
  /// **'حان وقت صلاة {prayer}'**
  String reminderNow(String prayer);

  /// No description provided for @reminderSunriseNow.
  ///
  /// In ar, this message translates to:
  /// **'الشروق الآن'**
  String get reminderSunriseNow;

  /// No description provided for @reminderTestTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير تجريبي'**
  String get reminderTestTitle;

  /// No description provided for @reminderTestBody.
  ///
  /// In ar, this message translates to:
  /// **'هكذا ستظهر تذكيرات الصلاة.'**
  String get reminderTestBody;

  /// No description provided for @reminderChannelSoundVibrate.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الصلاة'**
  String get reminderChannelSoundVibrate;

  /// No description provided for @reminderChannelSound.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الصلاة (دون اهتزاز)'**
  String get reminderChannelSound;

  /// No description provided for @reminderChannelVibrate.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الصلاة (صامتة مع اهتزاز)'**
  String get reminderChannelVibrate;

  /// No description provided for @reminderChannelSilent.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الصلاة (صامتة)'**
  String get reminderChannelSilent;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات عند أوقات الصلاة'**
  String get reminderChannelDescription;

  /// No description provided for @remindersHeading.
  ///
  /// In ar, this message translates to:
  /// **'التذكيرات'**
  String get remindersHeading;

  /// No description provided for @remindersSwitch.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني عند أوقات الصلاة'**
  String get remindersSwitch;

  /// No description provided for @remindersOff.
  ///
  /// In ar, this message translates to:
  /// **'التذكيرات متوقفة.'**
  String get remindersOff;

  /// No description provided for @remindersExplainTitle.
  ///
  /// In ar, this message translates to:
  /// **'السماح بالإشعارات؟'**
  String get remindersExplainTitle;

  /// No description provided for @remindersExplainBody.
  ///
  /// In ar, this message translates to:
  /// **'لتذكيرك عند أوقات الصلاة يحتاج التطبيق إلى عرض الإشعارات. تُجهَّز التذكيرات على جهازك، ولا يُرسَل شيء إلى أي جهة، ولا تتضمن موقعك أبدًا.'**
  String get remindersExplainBody;

  /// No description provided for @remindersDenied.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات متوقفة لهذا التطبيق، لذلك لن تظهر التذكيرات. افتح الإعدادات للسماح بها.'**
  String get remindersDenied;

  /// No description provided for @remindersNeedPlace.
  ///
  /// In ar, this message translates to:
  /// **'حدّد موقعك أولًا ليعرف التطبيق أوقات الصلاة.'**
  String get remindersNeedPlace;

  /// No description provided for @remindersWhich.
  ///
  /// In ar, this message translates to:
  /// **'أي الأوقات'**
  String get remindersWhich;

  /// No description provided for @remindersLead.
  ///
  /// In ar, this message translates to:
  /// **'قبل الوقت بـ'**
  String get remindersLead;

  /// No description provided for @remindersLeadNone.
  ///
  /// In ar, this message translates to:
  /// **'عند دخول الوقت'**
  String get remindersLeadNone;

  /// No description provided for @remindersSound.
  ///
  /// In ar, this message translates to:
  /// **'الصوت'**
  String get remindersSound;

  /// No description provided for @remindersSoundSystem.
  ///
  /// In ar, this message translates to:
  /// **'صوت إشعارات الهاتف'**
  String get remindersSoundSystem;

  /// No description provided for @remindersSoundSilent.
  ///
  /// In ar, this message translates to:
  /// **'صامت'**
  String get remindersSoundSilent;

  /// No description provided for @remindersVibrate.
  ///
  /// In ar, this message translates to:
  /// **'الاهتزاز'**
  String get remindersVibrate;

  /// No description provided for @remindersTest.
  ///
  /// In ar, this message translates to:
  /// **'إرسال تذكير تجريبي'**
  String get remindersTest;

  /// No description provided for @remindersTiming.
  ///
  /// In ar, this message translates to:
  /// **'عند إيقاف التوقيت الدقيق قد يتأخر النظام في إيصال التذكير، وأحيانًا حتى ساعة، عندما يوفّر الهاتف الطاقة.'**
  String get remindersTiming;

  /// No description provided for @remindersFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّرت جدولة بعض التذكيرات. ستُعاد المحاولة عند فتح التطبيق.'**
  String get remindersFailed;

  /// No description provided for @remindersNext.
  ///
  /// In ar, this message translates to:
  /// **'التذكير التالي: {prayer}، {time}'**
  String remindersNext(String prayer, String time);

  /// No description provided for @reminderSoon.
  ///
  /// In ar, this message translates to:
  /// **'{minutes, plural, few{صلاة {prayer} بعد {minutes} دقائق} many{صلاة {prayer} بعد {minutes} دقيقة} other{صلاة {prayer} بعد {minutes} دقيقة}}'**
  String reminderSoon(int minutes, String prayer);

  /// No description provided for @reminderSunriseSoon.
  ///
  /// In ar, this message translates to:
  /// **'{minutes, plural, few{الشروق بعد {minutes} دقائق} many{الشروق بعد {minutes} دقيقة} other{الشروق بعد {minutes} دقيقة}}'**
  String reminderSunriseSoon(int minutes);

  /// No description provided for @remindersLeadMinutes.
  ///
  /// In ar, this message translates to:
  /// **'{minutes, plural, few{قبل {minutes} دقائق} many{قبل {minutes} دقيقة} other{قبل {minutes} دقيقة}}'**
  String remindersLeadMinutes(int minutes);

  /// No description provided for @remindersCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد تذكيرات مجدولة} =1{تذكير واحد مجدول} two{تذكيران مجدولان} few{{count} تذكيرات مجدولة} many{{count} تذكيرًا مجدولًا} other{{count} تذكير مجدول}}'**
  String remindersCount(int count);

  /// No description provided for @remindersExact.
  ///
  /// In ar, this message translates to:
  /// **'التوقيت الدقيق'**
  String get remindersExact;

  /// No description provided for @remindersExactHint.
  ///
  /// In ar, this message translates to:
  /// **'يطلب من أندرويد إيصال كل تذكير في وقته. يحتاج هذا إلى إذن «المنبهات والتذكيرات» لهذا التطبيق، ومن دونه قد تتأخر التذكيرات.'**
  String get remindersExactHint;

  /// No description provided for @remindersExactExplainTitle.
  ///
  /// In ar, this message translates to:
  /// **'السماح بالتوقيت الدقيق؟'**
  String get remindersExactExplainTitle;

  /// No description provided for @remindersExactExplainBody.
  ///
  /// In ar, this message translates to:
  /// **'من دونه قد يتأخر أندرويد في إيصال التذكير، وأحيانًا حتى ساعة، عندما يوفّر الهاتف الطاقة. معه يستطيع أندرويد إيصال التذكيرات في وقتها. الشاشة التالية هي صفحة إعدادات أندرويد الخاصة بهذا الإذن. إن لم تسمح به تبقى التذكيرات تعمل لكنها قد تتأخر.'**
  String get remindersExactExplainBody;

  /// No description provided for @remindersExactMissing.
  ///
  /// In ar, this message translates to:
  /// **'التوقيت الدقيق غير مسموح لهذا التطبيق، لذلك قد تتأخر التذكيرات. افتح الإعدادات للسماح بـ«المنبهات والتذكيرات».'**
  String get remindersExactMissing;

  /// No description provided for @trackerTitle.
  ///
  /// In ar, this message translates to:
  /// **'متابع الصلاة'**
  String get trackerTitle;

  /// No description provided for @trackerIntro.
  ///
  /// In ar, this message translates to:
  /// **'علّم على الصلوات التي صلّيتها. يبقى هذا على هاتفك فقط.'**
  String get trackerIntro;

  /// No description provided for @trackerToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get trackerToday;

  /// No description provided for @trackerCount.
  ///
  /// In ar, this message translates to:
  /// **'صلّيت {count} من {total}'**
  String trackerCount(String count, String total);

  /// No description provided for @trackerSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ هذا التغيير فأُلغي. حاول مرة أخرى.'**
  String get trackerSaveFailed;

  /// No description provided for @trackerUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'التخزين غير متاح على هذا الهاتف، لذلك لا يمكن استخدام المتابع.'**
  String get trackerUnavailable;

  /// No description provided for @trackerDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف بيانات المتابع'**
  String get trackerDelete;

  /// No description provided for @trackerDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل بيانات المتابع؟'**
  String get trackerDeleteTitle;

  /// No description provided for @trackerDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'يزيل هذا كل صلاة معلَّمة من هذا الهاتف، ولا يمكن التراجع عنه.'**
  String get trackerDeleteBody;

  /// No description provided for @trackerDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get trackerDeleteConfirm;

  /// No description provided for @trackerDayLabel.
  ///
  /// In ar, this message translates to:
  /// **'{day}، صلّيت {count} من {total}'**
  String trackerDayLabel(String day, String count, String total);

  /// No description provided for @trackerNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن: {prayer}'**
  String trackerNow(Object prayer);

  /// No description provided for @trackerAccepted.
  ///
  /// In ar, this message translates to:
  /// **'تقبّل الله منك'**
  String get trackerAccepted;

  /// No description provided for @trackerPrayerLabel.
  ///
  /// In ar, this message translates to:
  /// **'{prayer}، {time}'**
  String trackerPrayerLabel(Object prayer, Object time);

  /// No description provided for @trackerOptions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات'**
  String get trackerOptions;

  /// No description provided for @trackerPreviousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر السابق'**
  String get trackerPreviousMonth;

  /// No description provided for @trackerNextMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر التالي'**
  String get trackerNextMonth;

  /// No description provided for @homeChoosePlace.
  ///
  /// In ar, this message translates to:
  /// **'اختر مدينتك لتظهر هنا مواقيت الصلاة.'**
  String get homeChoosePlace;

  /// No description provided for @homeChoosePlaceAction.
  ///
  /// In ar, this message translates to:
  /// **'اختر المدينة'**
  String get homeChoosePlaceAction;

  /// No description provided for @homeNextLabel.
  ///
  /// In ar, this message translates to:
  /// **'{prayer} الساعة {time}، {countdown}'**
  String homeNextLabel(Object countdown, Object prayer, Object time);

  /// No description provided for @homeAdhkarCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{ذكر واحد} =2{ذكران} few{{count} أذكار} other{{count} ذكرًا}}'**
  String homeAdhkarCount(num count);

  /// No description provided for @homeAdhkarSaid.
  ///
  /// In ar, this message translates to:
  /// **'قلت {done} من {total}'**
  String homeAdhkarSaid(Object done, Object total);

  /// No description provided for @homeAdhkarDone.
  ///
  /// In ar, this message translates to:
  /// **'أتممتها اليوم'**
  String get homeAdhkarDone;

  /// No description provided for @homeReadHadith.
  ///
  /// In ar, this message translates to:
  /// **'اقرأ الحديث وشرحه'**
  String get homeReadHadith;

  /// No description provided for @homeToolsLabel.
  ///
  /// In ar, this message translates to:
  /// **'أدوات'**
  String get homeToolsLabel;

  /// No description provided for @tasbeehTitle.
  ///
  /// In ar, this message translates to:
  /// **'السبحة'**
  String get tasbeehTitle;

  /// No description provided for @tasbeehHint.
  ///
  /// In ar, this message translates to:
  /// **'المس الشاشة في أي مكان للعدّ. يُحفظ العدد على هذا الهاتف.'**
  String get tasbeehHint;

  /// No description provided for @tasbeehCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'العدد {count}'**
  String tasbeehCountLabel(Object count);

  /// No description provided for @tasbeehOfTarget.
  ///
  /// In ar, this message translates to:
  /// **'من {target}'**
  String tasbeehOfTarget(Object target);

  /// No description provided for @tasbeehDhikrSource.
  ///
  /// In ar, this message translates to:
  /// **'رواه مسلم ({number})'**
  String tasbeehDhikrSource(Object number);

  /// No description provided for @tasbeehTapHint.
  ///
  /// In ar, this message translates to:
  /// **'المس للعدّ'**
  String get tasbeehTapHint;

  /// No description provided for @tasbeehTargetHeading.
  ///
  /// In ar, this message translates to:
  /// **'الهدف'**
  String get tasbeehTargetHeading;

  /// No description provided for @tasbeehNoTarget.
  ///
  /// In ar, this message translates to:
  /// **'بلا هدف'**
  String get tasbeehNoTarget;

  /// No description provided for @tasbeehRounds.
  ///
  /// In ar, this message translates to:
  /// **'الدورات المكتملة: {rounds}'**
  String tasbeehRounds(Object rounds);

  /// No description provided for @tasbeehTargetReached.
  ///
  /// In ar, this message translates to:
  /// **'اكتمل الهدف'**
  String get tasbeehTargetReached;

  /// No description provided for @tasbeehUndo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع عن الأخيرة'**
  String get tasbeehUndo;

  /// No description provided for @tasbeehReset.
  ///
  /// In ar, this message translates to:
  /// **'تصفير'**
  String get tasbeehReset;

  /// No description provided for @tasbeehResetTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصفير العدّاد؟'**
  String get tasbeehResetTitle;

  /// No description provided for @tasbeehResetBody.
  ///
  /// In ar, this message translates to:
  /// **'يعود العدد إلى الصفر.'**
  String get tasbeehResetBody;

  /// No description provided for @tasbeehSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ العدد على هذا الهاتف. يمكنك متابعة العدّ لكنه قد يضيع عند إغلاق التطبيق.'**
  String get tasbeehSaveFailed;

  /// No description provided for @favoritesTitle.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get favoritesTitle;

  /// No description provided for @favoriteAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المفضلة'**
  String get favoriteAdd;

  /// No description provided for @favoriteRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المفضلة'**
  String get favoriteRemove;

  /// No description provided for @favoritesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أحاديث في المفضلة بعد. افتح حديثًا والمس علامة الحفظ لتبقيه هنا.'**
  String get favoritesEmpty;

  /// No description provided for @favoritesFallbackTitle.
  ///
  /// In ar, this message translates to:
  /// **'حديث {id}'**
  String favoritesFallbackTitle(Object id);

  /// No description provided for @favoritesClear.
  ///
  /// In ar, this message translates to:
  /// **'مسح المفضلة'**
  String get favoritesClear;

  /// No description provided for @favoritesClearTitle.
  ///
  /// In ar, this message translates to:
  /// **'إزالة كل المفضلة؟'**
  String get favoritesClearTitle;

  /// No description provided for @favoritesClearBody.
  ///
  /// In ar, this message translates to:
  /// **'يزيل هذا القائمة من هذا الهاتف، ولا تتأثر الأحاديث نفسها.'**
  String get favoritesClearBody;

  /// No description provided for @favoritesClearConfirm.
  ///
  /// In ar, this message translates to:
  /// **'إزالة'**
  String get favoritesClearConfirm;

  /// No description provided for @deleteAllHeading.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك'**
  String get deleteAllHeading;

  /// No description provided for @deleteAllBody.
  ///
  /// In ar, this message translates to:
  /// **'كل ما يحفظه التطبيق عنك موجود على هذا الهاتف: موقعك واختيارات الصلاة والتذكيرات والمتابع والعدّاد والمفضلة والنسخ المحفوظة وهذه الإعدادات.'**
  String get deleteAllBody;

  /// No description provided for @deleteAllButton.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل بياناتي'**
  String get deleteAllButton;

  /// No description provided for @deleteAllTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل بياناتك؟'**
  String get deleteAllTitle;

  /// No description provided for @deleteAllConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'يزيل هذا كل ما سبق من هذا الهاتف ويلغي التذكيرات المجدولة، ولا يمكن التراجع عنه.'**
  String get deleteAllConfirmBody;

  /// No description provided for @deleteAllConfirm.
  ///
  /// In ar, this message translates to:
  /// **'حذف الكل'**
  String get deleteAllConfirm;

  /// No description provided for @deleteAllDone.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت كل بياناتك.'**
  String get deleteAllDone;

  /// No description provided for @deleteAllPartial.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حذف بعض بياناتك. حاول مرة أخرى.'**
  String get deleteAllPartial;

  /// No description provided for @aboutUserDataBody.
  ///
  /// In ar, this message translates to:
  /// **'موقعك والتذكيرات والمتابع والعدّاد والمفضلة محفوظة على هذا الهاتف فقط ولا تُرسل إلى أي جهة. يمكنك حذفها من الإعدادات ثم حذف كل بياناتي.'**
  String get aboutUserDataBody;

  /// No description provided for @aboutCompassHeading.
  ///
  /// In ar, this message translates to:
  /// **'البوصلة'**
  String get aboutCompassHeading;

  /// No description provided for @aboutCompassBody.
  ///
  /// In ar, this message translates to:
  /// **'يستخدم التصحيح من الشمال المغناطيسي إلى الشمال الحقيقي النموذج المغناطيسي العالمي 2025 (الإدارة الوطنية للمحيطات والغلاف الجوي الأمريكية والمسح الجيولوجي البريطاني)، ويُحسب على جهازك.'**
  String get aboutCompassBody;

  /// No description provided for @quranUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نص القرآن الكريم غير مضمَّن في هذا الإصدار بعد.'**
  String get quranUnavailable;

  /// No description provided for @quranContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة القراءة'**
  String get quranContinue;

  /// No description provided for @quranContinueAt.
  ///
  /// In ar, this message translates to:
  /// **'{sura}، الآية {verse}'**
  String quranContinueAt(Object sura, Object verse);

  /// No description provided for @quranBookmarks.
  ///
  /// In ar, this message translates to:
  /// **'العلامات'**
  String get quranBookmarks;

  /// No description provided for @quranNoBookmarks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد علامات بعد. في السورة، اضغط مطولًا على آية لوضع علامة عليها.'**
  String get quranNoBookmarks;

  /// No description provided for @quranSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'البحث في القرآن'**
  String get quranSearchHint;

  /// No description provided for @quranSearchTooShort.
  ///
  /// In ar, this message translates to:
  /// **'اكتب حرفين على الأقل.'**
  String get quranSearchTooShort;

  /// No description provided for @quranSearchCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{وُجدت آية واحدة} =2{وُجدت آيتان} few{وُجدت {count} آيات} other{وُجدت {count} آية}}'**
  String quranSearchCount(num count);

  /// No description provided for @quranNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد آية مطابقة.'**
  String get quranNoResults;

  /// No description provided for @quranJump.
  ///
  /// In ar, this message translates to:
  /// **'الانتقال إلى آية'**
  String get quranJump;

  /// No description provided for @quranJumpSura.
  ///
  /// In ar, this message translates to:
  /// **'رقم السورة (١ إلى ١١٤)'**
  String get quranJumpSura;

  /// No description provided for @quranJumpVerseLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الآية'**
  String get quranJumpVerseLabel;

  /// No description provided for @quranJumpVerse.
  ///
  /// In ar, this message translates to:
  /// **'رقم الآية (١ إلى {max})'**
  String quranJumpVerse(Object max);

  /// No description provided for @quranGo.
  ///
  /// In ar, this message translates to:
  /// **'انتقال'**
  String get quranGo;

  /// No description provided for @quranVerses.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{آية واحدة} =2{آيتان} few{{count} آيات} other{{count} آية}}'**
  String quranVerses(num count);

  /// No description provided for @quranVerseLabel.
  ///
  /// In ar, this message translates to:
  /// **'الآية {number}'**
  String quranVerseLabel(Object number);

  /// No description provided for @quranSuraTitle.
  ///
  /// In ar, this message translates to:
  /// **'سورة {name}'**
  String quranSuraTitle(Object name);

  /// No description provided for @quranJuz.
  ///
  /// In ar, this message translates to:
  /// **'الجزء {number}'**
  String quranJuz(Object number);

  /// No description provided for @quranPage.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {number}'**
  String quranPage(Object number);

  /// No description provided for @quranBookmarkAdd.
  ///
  /// In ar, this message translates to:
  /// **'وضع علامة على هذه الآية'**
  String get quranBookmarkAdd;

  /// No description provided for @quranBookmarkRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة العلامة'**
  String get quranBookmarkRemove;

  /// No description provided for @quranRiwaya.
  ///
  /// In ar, this message translates to:
  /// **'الرواية'**
  String get quranRiwaya;

  /// No description provided for @quranRiwayaHafs.
  ///
  /// In ar, this message translates to:
  /// **'حفص عن عاصم'**
  String get quranRiwayaHafs;

  /// No description provided for @quranRiwayaWarsh.
  ///
  /// In ar, this message translates to:
  /// **'ورش عن نافع'**
  String get quranRiwayaWarsh;

  /// No description provided for @quranRiwayaQalun.
  ///
  /// In ar, this message translates to:
  /// **'قالون عن نافع'**
  String get quranRiwayaQalun;

  /// No description provided for @quranRiwayaHafsWhere.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر انتشارًا'**
  String get quranRiwayaHafsWhere;

  /// No description provided for @quranRiwayaWarshWhere.
  ///
  /// In ar, this message translates to:
  /// **'المغرب العربي وغرب أفريقيا'**
  String get quranRiwayaWarshWhere;

  /// No description provided for @quranRiwayaQalunWhere.
  ///
  /// In ar, this message translates to:
  /// **'ليبيا وتونس'**
  String get quranRiwayaQalunWhere;

  /// No description provided for @quranRiwayaUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح هذه الرواية، فبقي المصحف برواية حفص.'**
  String get quranRiwayaUnavailable;

  /// No description provided for @quranReadingOptions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات القراءة'**
  String get quranReadingOptions;

  /// No description provided for @quranReadingMode.
  ///
  /// In ar, this message translates to:
  /// **'وضع القراءة'**
  String get quranReadingMode;

  /// No description provided for @quranReadingModeMushaf.
  ///
  /// In ar, this message translates to:
  /// **'المصحف'**
  String get quranReadingModeMushaf;

  /// No description provided for @quranReadingModeVerseByVerse.
  ///
  /// In ar, this message translates to:
  /// **'آية بآية'**
  String get quranReadingModeVerseByVerse;

  /// No description provided for @quranTranslation.
  ///
  /// In ar, this message translates to:
  /// **'الترجمة'**
  String get quranTranslation;

  /// No description provided for @quranChooseTranslation.
  ///
  /// In ar, this message translates to:
  /// **'اختر ترجمة'**
  String get quranChooseTranslation;

  /// No description provided for @quranTranslationNone.
  ///
  /// In ar, this message translates to:
  /// **'بلا ترجمة'**
  String get quranTranslationNone;

  /// No description provided for @quranTranslationSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو المؤلف أو اللغة'**
  String get quranTranslationSearchHint;

  /// No description provided for @quranTranslationNoMatch.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ترجمة مطابقة.'**
  String get quranTranslationNoMatch;

  /// No description provided for @quranTranslationCredit.
  ///
  /// In ar, this message translates to:
  /// **'الترجمة: {name}'**
  String quranTranslationCredit(Object name);

  /// No description provided for @quranTafsir.
  ///
  /// In ar, this message translates to:
  /// **'التفسير'**
  String get quranTafsir;

  /// No description provided for @quranChooseTafsir.
  ///
  /// In ar, this message translates to:
  /// **'اختر تفسيرًا'**
  String get quranChooseTafsir;

  /// No description provided for @quranTafsirNone.
  ///
  /// In ar, this message translates to:
  /// **'بلا تفسير'**
  String get quranTafsirNone;

  /// No description provided for @quranTafsirSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو المؤلف أو اللغة'**
  String get quranTafsirSearchHint;

  /// No description provided for @quranTafsirNoMatch.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تفسير مطابق.'**
  String get quranTafsirNoMatch;

  /// No description provided for @quranTafsirCredit.
  ///
  /// In ar, this message translates to:
  /// **'التفسير: {name}'**
  String quranTafsirCredit(Object name);

  /// No description provided for @quranTafsirRead.
  ///
  /// In ar, this message translates to:
  /// **'قراءة التفسير'**
  String get quranTafsirRead;

  /// No description provided for @quranTafsirDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'هذا اجتهاد أحد العلماء في التفسير، وليس نص القرآن نفسه.'**
  String get quranTafsirDisclaimer;

  /// No description provided for @quranRecitation.
  ///
  /// In ar, this message translates to:
  /// **'التلاوة الصوتية'**
  String get quranRecitation;

  /// No description provided for @quranChooseReciter.
  ///
  /// In ar, this message translates to:
  /// **'اختر قارئًا'**
  String get quranChooseReciter;

  /// No description provided for @quranReciterNone.
  ///
  /// In ar, this message translates to:
  /// **'بدون قارئ'**
  String get quranReciterNone;

  /// No description provided for @quranReciters.
  ///
  /// In ar, this message translates to:
  /// **'القراء'**
  String get quranReciters;

  /// No description provided for @quranWordOther.
  ///
  /// In ar, this message translates to:
  /// **'الكلمة مختلفة'**
  String get quranWordOther;

  /// No description provided for @quranSoundOther.
  ///
  /// In ar, this message translates to:
  /// **'النطق مختلف'**
  String get quranSoundOther;

  /// No description provided for @quranWordTip.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي كلمة ملوّنة لتسمع الفرق عن حفص.'**
  String get quranWordTip;

  /// No description provided for @quranWordTipDone.
  ///
  /// In ar, this message translates to:
  /// **'فهمت'**
  String get quranWordTipDone;

  /// No description provided for @quranWordListen.
  ///
  /// In ar, this message translates to:
  /// **'استمع للفرق'**
  String get quranWordListen;

  /// No description provided for @quranWordColours.
  ///
  /// In ar, this message translates to:
  /// **'تلوين الفروق عن حفص'**
  String get quranWordColours;

  /// No description provided for @quranWordColoursNote.
  ///
  /// In ar, this message translates to:
  /// **'لا يشمل التلوين كل الفروق، كمقادير المدود.'**
  String get quranWordColoursNote;

  /// No description provided for @quranRecitersOf.
  ///
  /// In ar, this message translates to:
  /// **'قراء {riwaya}'**
  String quranRecitersOf(String riwaya);

  /// No description provided for @quranVerseDownload.
  ///
  /// In ar, this message translates to:
  /// **'تحميل الآية'**
  String get quranVerseDownload;

  /// No description provided for @quranVerseDownloading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحميل الآية'**
  String get quranVerseDownloading;

  /// No description provided for @quranReciterNoRecording.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد تسجيل لهذا الموضع بصوت هذا القارئ. اختر قارئًا آخر.'**
  String get quranReciterNoRecording;

  /// No description provided for @quranReciterMissing.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح بصوت هذا القارئ: {suras}'**
  String quranReciterMissing(String suras);

  /// No description provided for @quranDownloads.
  ///
  /// In ar, this message translates to:
  /// **'التحميلات'**
  String get quranDownloads;

  /// No description provided for @quranDownloadReciter.
  ///
  /// In ar, this message translates to:
  /// **'تحميل التلاوة'**
  String get quranDownloadReciter;

  /// No description provided for @quranDownloadMushaf.
  ///
  /// In ar, this message translates to:
  /// **'تحميل المصحف كاملًا'**
  String get quranDownloadMushaf;

  /// No description provided for @quranDownloadMushafBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحفظ تلاوة {reciter} داخل التطبيق. الحجم التقريبي {size}. أبقِ التطبيق مفتوحًا أثناء التحميل، وإن أغلقته يُكمل من حيث توقف.'**
  String quranDownloadMushafBody(String reciter, String size);

  /// No description provided for @quranDownloadMushafBodyPlain.
  ///
  /// In ar, this message translates to:
  /// **'ستُحفظ تلاوة {reciter} داخل التطبيق. أبقِ التطبيق مفتوحًا أثناء التحميل، وإن أغلقته يُكمل من حيث توقف.'**
  String quranDownloadMushafBodyPlain(String reciter);

  /// No description provided for @quranDownloadStart.
  ///
  /// In ar, this message translates to:
  /// **'تحميل'**
  String get quranDownloadStart;

  /// No description provided for @quranDownloadPause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get quranDownloadPause;

  /// No description provided for @quranDownloadResume.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get quranDownloadResume;

  /// No description provided for @quranDownloadCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التحميل'**
  String get quranDownloadCancel;

  /// No description provided for @quranDownloadWhole.
  ///
  /// In ar, this message translates to:
  /// **'المصحف كامل على جهازك'**
  String get quranDownloadWhole;

  /// No description provided for @quranDownloadRunning.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل: {done} من {total} آية'**
  String quranDownloadRunning(String done, String total);

  /// No description provided for @quranDownloadPaused.
  ///
  /// In ar, this message translates to:
  /// **'التحميل متوقف مؤقتًا'**
  String get quranDownloadPaused;

  /// No description provided for @quranDownloadWifi.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار شبكة واي فاي'**
  String get quranDownloadWifi;

  /// No description provided for @quranDownloadConnection.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال، وستُعاد المحاولة تلقائيًا'**
  String get quranDownloadConnection;

  /// No description provided for @quranDownloadStorage.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الحفظ. تأكد من وجود مساحة كافية ثم تابع.'**
  String get quranDownloadStorage;

  /// No description provided for @quranDownloadSura.
  ///
  /// In ar, this message translates to:
  /// **'تحميل سورة {sura}'**
  String quranDownloadSura(String sura);

  /// No description provided for @quranDownloadSuraRemove.
  ///
  /// In ar, this message translates to:
  /// **'حذف تلاوة سورة {sura}'**
  String quranDownloadSuraRemove(String sura);

  /// No description provided for @quranDownloadSuraWaiting.
  ///
  /// In ar, this message translates to:
  /// **'سورة {sura} قيد التحميل، اضغط للإلغاء'**
  String quranDownloadSuraWaiting(String sura);

  /// No description provided for @quranDownloadSuras.
  ///
  /// In ar, this message translates to:
  /// **'السور'**
  String get quranDownloadSuras;

  /// No description provided for @quranDownloadOnDevice.
  ///
  /// In ar, this message translates to:
  /// **'على الجهاز'**
  String get quranDownloadOnDevice;

  /// No description provided for @quranDownloadAbout.
  ///
  /// In ar, this message translates to:
  /// **'نحو {size}'**
  String quranDownloadAbout(String size);

  /// No description provided for @quranDownloadRemoveAll.
  ///
  /// In ar, this message translates to:
  /// **'حذف تلاوات القارئ'**
  String get quranDownloadRemoveAll;

  /// No description provided for @quranDownloadRemoveTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف التلاوة؟'**
  String get quranDownloadRemoveTitle;

  /// No description provided for @quranDownloadRemoveBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف {size} من هذا الجهاز، ويمكنك تحميلها مرة أخرى.'**
  String quranDownloadRemoveBody(String size);

  /// No description provided for @quranDownloadRemove.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get quranDownloadRemove;

  /// No description provided for @quranDownloadsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تلاوات محفوظة بعد'**
  String get quranDownloadsEmpty;

  /// No description provided for @quranDownloadsTotal.
  ///
  /// In ar, this message translates to:
  /// **'المساحة المستخدمة'**
  String get quranDownloadsTotal;

  /// No description provided for @quranKeepListened.
  ///
  /// In ar, this message translates to:
  /// **'حفظ ما أستمع إليه'**
  String get quranKeepListened;

  /// No description provided for @quranKeepListenedBody.
  ///
  /// In ar, this message translates to:
  /// **'كل آية تسمعها تبقى على جهازك، فلا يعاد تحميلها.'**
  String get quranKeepListenedBody;

  /// No description provided for @quranMobileData.
  ///
  /// In ar, this message translates to:
  /// **'التحميل عبر بيانات الهاتف'**
  String get quranMobileData;

  /// No description provided for @quranMobileDataBody.
  ///
  /// In ar, this message translates to:
  /// **'عند إيقافه يكون التحميل عبر الواي فاي فقط.'**
  String get quranMobileDataBody;

  /// No description provided for @quranDownloadsCredit.
  ///
  /// In ar, this message translates to:
  /// **'التلاوات من Quran Foundation وMP3Quran.net، ولكل قارئ حقه في تلاوته.'**
  String get quranDownloadsCredit;

  /// No description provided for @sizeGigabytes.
  ///
  /// In ar, this message translates to:
  /// **'{size} جيجابايت'**
  String sizeGigabytes(String size);

  /// No description provided for @sizeMegabytes.
  ///
  /// In ar, this message translates to:
  /// **'{size} ميجابايت'**
  String sizeMegabytes(String size);

  /// No description provided for @quranRecitersAll.
  ///
  /// In ar, this message translates to:
  /// **'كل القراء'**
  String get quranRecitersAll;

  /// No description provided for @quranRecitersKnown.
  ///
  /// In ar, this message translates to:
  /// **'قراء مشهورون'**
  String get quranRecitersKnown;

  /// No description provided for @quranReciterSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم القارئ'**
  String get quranReciterSearch;

  /// No description provided for @quranReciterSearchNone.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد قارئ بهذا الاسم.'**
  String get quranReciterSearchNone;

  /// No description provided for @quranSuraCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{سورة واحدة} =2{سورتان} few{{count} سور} other{{count} سورة}}'**
  String quranSuraCount(num count);

  /// No description provided for @quranReciterOnly.
  ///
  /// In ar, this message translates to:
  /// **'المتاح بصوت هذا القارئ: {suras}'**
  String quranReciterOnly(String suras);

  /// No description provided for @quranDownloadAvailable.
  ///
  /// In ar, this message translates to:
  /// **'تحميل كل السور المتاحة'**
  String get quranDownloadAvailable;

  /// No description provided for @quranReciterChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختر هذا القارئ'**
  String get quranReciterChoose;

  /// No description provided for @quranReciterCurrent.
  ///
  /// In ar, this message translates to:
  /// **'القارئ الحالي'**
  String get quranReciterCurrent;

  /// No description provided for @quranStyleMurattal.
  ///
  /// In ar, this message translates to:
  /// **'مرتّل'**
  String get quranStyleMurattal;

  /// No description provided for @quranStyleMujawwad.
  ///
  /// In ar, this message translates to:
  /// **'مجوّد'**
  String get quranStyleMujawwad;

  /// No description provided for @quranStyleMuallim.
  ///
  /// In ar, this message translates to:
  /// **'معلّم'**
  String get quranStyleMuallim;

  /// No description provided for @quranListen.
  ///
  /// In ar, this message translates to:
  /// **'استماع'**
  String get quranListen;

  /// No description provided for @quranAudioPlay.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل'**
  String get quranAudioPlay;

  /// No description provided for @quranAudioPause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get quranAudioPause;

  /// No description provided for @quranAudioPrevious.
  ///
  /// In ar, this message translates to:
  /// **'الآية السابقة'**
  String get quranAudioPrevious;

  /// No description provided for @quranAudioNext.
  ///
  /// In ar, this message translates to:
  /// **'الآية التالية'**
  String get quranAudioNext;

  /// No description provided for @quranAudioStop.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get quranAudioStop;

  /// No description provided for @quranAudioOptions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات التلاوة'**
  String get quranAudioOptions;

  /// No description provided for @quranAudioSpeed.
  ///
  /// In ar, this message translates to:
  /// **'السرعة'**
  String get quranAudioSpeed;

  /// No description provided for @quranAudioRepeat.
  ///
  /// In ar, this message translates to:
  /// **'تكرار الآية'**
  String get quranAudioRepeat;

  /// No description provided for @quranAudioRepeatOnce.
  ///
  /// In ar, this message translates to:
  /// **'مرة'**
  String get quranAudioRepeatOnce;

  /// No description provided for @quranAudioSleep.
  ///
  /// In ar, this message translates to:
  /// **'مؤقت النوم'**
  String get quranAudioSleep;

  /// No description provided for @quranAudioSleepOff.
  ///
  /// In ar, this message translates to:
  /// **'بدون'**
  String get quranAudioSleepOff;

  /// No description provided for @quranAudioSleepMinutes.
  ///
  /// In ar, this message translates to:
  /// **'{minutes} د'**
  String quranAudioSleepMinutes(Object minutes);

  /// No description provided for @quranAudioSleepAt.
  ///
  /// In ar, this message translates to:
  /// **'يتوقف الساعة {time}'**
  String quranAudioSleepAt(Object time);

  /// No description provided for @quranAudioChangeReciter.
  ///
  /// In ar, this message translates to:
  /// **'تغيير القارئ'**
  String get quranAudioChangeReciter;

  /// No description provided for @quranQiraat.
  ///
  /// In ar, this message translates to:
  /// **'اختلافات القراءات'**
  String get quranQiraat;

  /// No description provided for @quranQiraatNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد اختلافات قراءات معتمدة في هذه الآية.'**
  String get quranQiraatNone;

  /// No description provided for @quranQiraatDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'هذه قراءات أصيلة متواترة للقرآن، وليست تفسيرات بديلة.'**
  String get quranQiraatDisclaimer;

  /// No description provided for @quranQiraatCredit.
  ///
  /// In ar, this message translates to:
  /// **'بيانات القراءات: مؤسسة القرآن (Quran Foundation).'**
  String get quranQiraatCredit;

  /// No description provided for @quranQiraatCategoryMeaning.
  ///
  /// In ar, this message translates to:
  /// **'المعنى'**
  String get quranQiraatCategoryMeaning;

  /// No description provided for @quranQiraatCategoryWording.
  ///
  /// In ar, this message translates to:
  /// **'الرسم'**
  String get quranQiraatCategoryWording;

  /// No description provided for @quranQiraatCategoryPronunciation.
  ///
  /// In ar, this message translates to:
  /// **'اللفظ'**
  String get quranQiraatCategoryPronunciation;

  /// No description provided for @quranSearchTabQuran.
  ///
  /// In ar, this message translates to:
  /// **'نص القرآن'**
  String get quranSearchTabQuran;

  /// No description provided for @quranTranslationSearchPrompt.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة للبحث في الترجمة.'**
  String get quranTranslationSearchPrompt;

  /// No description provided for @quranTranslationSearchNeedsEdition.
  ///
  /// In ar, this message translates to:
  /// **'اختر ترجمة أولاً للبحث في نصها.'**
  String get quranTranslationSearchNeedsEdition;

  /// No description provided for @quranSearchLoadMore.
  ///
  /// In ar, this message translates to:
  /// **'تحميل المزيد'**
  String get quranSearchLoadMore;

  /// No description provided for @quranSearchLoadMoreFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل مزيد من النتائج.'**
  String get quranSearchLoadMoreFailed;

  /// No description provided for @quranSurasHeading.
  ///
  /// In ar, this message translates to:
  /// **'السور'**
  String get quranSurasHeading;

  /// No description provided for @quranCredit.
  ///
  /// In ar, this message translates to:
  /// **'نص القرآن: مشروع تنزيل (tanzil.net)، مستخدَم دون أي تغيير وفق ترخيصه.'**
  String get quranCredit;

  /// No description provided for @aboutQuranHeading.
  ///
  /// In ar, this message translates to:
  /// **'نص القرآن الكريم'**
  String get aboutQuranHeading;

  /// No description provided for @aboutQuranBody.
  ///
  /// In ar, this message translates to:
  /// **'نص القرآن من مشروع تنزيل: Tanzil Quran Text (Uthmani, Version 1.1), Copyright (C) 2007-2026 Tanzil Project. الترخيص: المشاع الإبداعي، نَسب المُصنَّف 3.0. يُستخدم النص كما نُشر تمامًا دون أي تغيير، مع إشعار حقوقه. التحديثات: tanzil.net.'**
  String get aboutQuranBody;

  /// No description provided for @shareAsText.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة كنص'**
  String get shareAsText;

  /// No description provided for @shareAsImage.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة كصورة'**
  String get shareAsImage;

  /// No description provided for @shareCardShareOne.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الصورة'**
  String get shareCardShareOne;

  /// No description provided for @shareCardShareMany.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =2{مشاركة الصورتين} few{مشاركة الصور الـ{count}} other{مشاركة الصور الـ{count}}}'**
  String shareCardShareMany(num count);

  /// No description provided for @verseShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الآيات'**
  String get verseShare;

  /// No description provided for @verseSura.
  ///
  /// In ar, this message translates to:
  /// **'سورة {sura}'**
  String verseSura(Object sura);

  /// No description provided for @cardPublished.
  ///
  /// In ar, this message translates to:
  /// **'تم النشر بواسطة تطبيق {app}'**
  String cardPublished(Object app);

  /// No description provided for @verseShareImage.
  ///
  /// In ar, this message translates to:
  /// **'صورة'**
  String get verseShareImage;

  /// No description provided for @verseSharePage.
  ///
  /// In ar, this message translates to:
  /// **'صفحة'**
  String get verseSharePage;

  /// No description provided for @verseShareText.
  ///
  /// In ar, this message translates to:
  /// **'نص'**
  String get verseShareText;

  /// No description provided for @verseCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الآيات'**
  String get verseCardTitle;

  /// No description provided for @verseReference.
  ///
  /// In ar, this message translates to:
  /// **'سورة {sura} · الآية {number}'**
  String verseReference(Object number, Object sura);

  /// No description provided for @verseReferenceRange.
  ///
  /// In ar, this message translates to:
  /// **'سورة {sura} · الآيات {from}–{to}'**
  String verseReferenceRange(Object from, Object sura, Object to);

  /// No description provided for @cardInvitation.
  ///
  /// In ar, this message translates to:
  /// **'حمّل {app} · أندرويد وآيفون'**
  String cardInvitation(Object app);

  /// No description provided for @verseFrom.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get verseFrom;

  /// No description provided for @verseTo.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get verseTo;

  /// No description provided for @verseDesignMushaf.
  ///
  /// In ar, this message translates to:
  /// **'صفحة مصحف'**
  String get verseDesignMushaf;

  /// No description provided for @verseDesignNight.
  ///
  /// In ar, this message translates to:
  /// **'ليل'**
  String get verseDesignNight;

  /// No description provided for @verseDesignMihrab.
  ///
  /// In ar, this message translates to:
  /// **'محراب'**
  String get verseDesignMihrab;

  /// No description provided for @verseDesignEmerald.
  ///
  /// In ar, this message translates to:
  /// **'زمرّد وذهب'**
  String get verseDesignEmerald;

  /// No description provided for @verseDesignDawn.
  ///
  /// In ar, this message translates to:
  /// **'فجر'**
  String get verseDesignDawn;

  /// No description provided for @verseDesignIvory.
  ///
  /// In ar, this message translates to:
  /// **'عاج'**
  String get verseDesignIvory;

  /// No description provided for @verseDesignLight.
  ///
  /// In ar, this message translates to:
  /// **'نور'**
  String get verseDesignLight;

  /// No description provided for @verseVideo.
  ///
  /// In ar, this message translates to:
  /// **'فيديو للآيات'**
  String get verseVideo;

  /// No description provided for @verseVideoMake.
  ///
  /// In ar, this message translates to:
  /// **'اعمل الفيديو'**
  String get verseVideoMake;

  /// No description provided for @verseVideoNature.
  ///
  /// In ar, this message translates to:
  /// **'طبيعة'**
  String get verseVideoNature;

  /// No description provided for @verseVideoMotion.
  ///
  /// In ar, this message translates to:
  /// **'حركة'**
  String get verseVideoMotion;

  /// No description provided for @verseVideoScript.
  ///
  /// In ar, this message translates to:
  /// **'خط'**
  String get verseVideoScript;

  /// No description provided for @verseVideoOccasions.
  ///
  /// In ar, this message translates to:
  /// **'مناسبات'**
  String get verseVideoOccasions;

  /// No description provided for @verseVideoVerse.
  ///
  /// In ar, this message translates to:
  /// **'الآية'**
  String get verseVideoVerse;

  /// No description provided for @verseVideoStyleRamadan.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get verseVideoStyleRamadan;

  /// No description provided for @verseVideoStyleFriday.
  ///
  /// In ar, this message translates to:
  /// **'الجمعة'**
  String get verseVideoStyleFriday;

  /// No description provided for @verseVideoStyleLastTen.
  ///
  /// In ar, this message translates to:
  /// **'العشر الأواخر'**
  String get verseVideoStyleLastTen;

  /// No description provided for @verseVideoStyleEidFitr.
  ///
  /// In ar, this message translates to:
  /// **'عيد الفطر'**
  String get verseVideoStyleEidFitr;

  /// No description provided for @verseVideoRamadanIn.
  ///
  /// In ar, this message translates to:
  /// **'باقي على رمضان'**
  String get verseVideoRamadanIn;

  /// No description provided for @verseVideoRamadanDays.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, one{يوم تقريبًا} two{يوم تقريبًا} few{أيام تقريبًا} many{يومًا تقريبًا} other{يوم تقريبًا}}'**
  String verseVideoRamadanDays(int days);

  /// No description provided for @verseVideoRamadanTitle.
  ///
  /// In ar, this message translates to:
  /// **'شهر\nرمضان'**
  String get verseVideoRamadanTitle;

  /// No description provided for @verseVideoFridayOver.
  ///
  /// In ar, this message translates to:
  /// **'يوم الجمعة'**
  String get verseVideoFridayOver;

  /// No description provided for @verseVideoFridayTitle.
  ///
  /// In ar, this message translates to:
  /// **'صلّوا\nعلى النبي'**
  String get verseVideoFridayTitle;

  /// No description provided for @verseVideoLastTenTitle.
  ///
  /// In ar, this message translates to:
  /// **'العشر\nالأواخر'**
  String get verseVideoLastTenTitle;

  /// No description provided for @verseVideoLastTenUnder.
  ///
  /// In ar, this message translates to:
  /// **'من رمضان'**
  String get verseVideoLastTenUnder;

  /// No description provided for @verseVideoEidFitrTitle.
  ///
  /// In ar, this message translates to:
  /// **'عيد\nالفطر'**
  String get verseVideoEidFitrTitle;

  /// No description provided for @verseVideoMoodCinema.
  ///
  /// In ar, this message translates to:
  /// **'سينما'**
  String get verseVideoMoodCinema;

  /// No description provided for @verseVideoMoodOldFilm.
  ///
  /// In ar, this message translates to:
  /// **'فيلم قديم'**
  String get verseVideoMoodOldFilm;

  /// No description provided for @verseVideoMoodNatural.
  ///
  /// In ar, this message translates to:
  /// **'طبيعي'**
  String get verseVideoMoodNatural;

  /// No description provided for @verseVideoMoodWarm.
  ///
  /// In ar, this message translates to:
  /// **'دافئ'**
  String get verseVideoMoodWarm;

  /// No description provided for @verseVideoMoodMoonlight.
  ///
  /// In ar, this message translates to:
  /// **'ضوء القمر'**
  String get verseVideoMoodMoonlight;

  /// No description provided for @verseVideoReciter.
  ///
  /// In ar, this message translates to:
  /// **'القارئ'**
  String get verseVideoReciter;

  /// No description provided for @verseVideoSilent.
  ///
  /// In ar, this message translates to:
  /// **'بدون صوت'**
  String get verseVideoSilent;

  /// No description provided for @verseVideoReciterChange.
  ///
  /// In ar, this message translates to:
  /// **'اختيار قارئ'**
  String get verseVideoReciterChange;

  /// No description provided for @verseVideoLook.
  ///
  /// In ar, this message translates to:
  /// **'الشكل'**
  String get verseVideoLook;

  /// No description provided for @verseVideoFrame.
  ///
  /// In ar, this message translates to:
  /// **'المقاس'**
  String get verseVideoFrame;

  /// No description provided for @verseVideoFrameFull.
  ///
  /// In ar, this message translates to:
  /// **'ملء الشاشة'**
  String get verseVideoFrameFull;

  /// No description provided for @verseVideoFrameBand.
  ///
  /// In ar, this message translates to:
  /// **'شريط عريض'**
  String get verseVideoFrameBand;

  /// No description provided for @verseVideoInk.
  ///
  /// In ar, this message translates to:
  /// **'لون الخط'**
  String get verseVideoInk;

  /// No description provided for @verseVideoInkWhite.
  ///
  /// In ar, this message translates to:
  /// **'أبيض'**
  String get verseVideoInkWhite;

  /// No description provided for @verseVideoInkGold.
  ///
  /// In ar, this message translates to:
  /// **'ذهبي'**
  String get verseVideoInkGold;

  /// No description provided for @verseVideoFont.
  ///
  /// In ar, this message translates to:
  /// **'نوع الخط'**
  String get verseVideoFont;

  /// No description provided for @verseVideoFontMushaf.
  ///
  /// In ar, this message translates to:
  /// **'خط المصحف'**
  String get verseVideoFontMushaf;

  /// No description provided for @verseVideoFontAmiri.
  ///
  /// In ar, this message translates to:
  /// **'أميري'**
  String get verseVideoFontAmiri;

  /// No description provided for @verseVideoSurprise.
  ///
  /// In ar, this message translates to:
  /// **'فاجئني'**
  String get verseVideoSurprise;

  /// No description provided for @verseVideoPreparing.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحضير التلاوة…'**
  String get verseVideoPreparing;

  /// No description provided for @verseVideoMaking.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ عمل الفيديو… {percent}٪'**
  String verseVideoMaking(String percent);

  /// No description provided for @verseVideoKeepOpen.
  ///
  /// In ar, this message translates to:
  /// **'اترك التطبيق مفتوحًا حتى ينتهي.'**
  String get verseVideoKeepOpen;

  /// No description provided for @verseVideoCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get verseVideoCancel;

  /// No description provided for @verseVideoVoiceFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل التلاوة. تأكد من الاتصال، أو اختر «بدون صوت».'**
  String get verseVideoVoiceFailed;

  /// No description provided for @verseVideoReady.
  ///
  /// In ar, this message translates to:
  /// **'الفيديو جاهز'**
  String get verseVideoReady;

  /// No description provided for @verseVideoSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ في الصور'**
  String get verseVideoSave;

  /// No description provided for @verseVideoSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ الفيديو في الصور'**
  String get verseVideoSaved;

  /// No description provided for @verseVideoSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ الفيديو في الصور'**
  String get verseVideoSaveFailed;

  /// No description provided for @verseVideoShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get verseVideoShare;

  /// No description provided for @verseVideoFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر عمل الفيديو. حاول مرة أخرى.'**
  String get verseVideoFailed;

  /// No description provided for @verseVideoDesignLabel.
  ///
  /// In ar, this message translates to:
  /// **'شكل الفيديو: {name}، {reference}'**
  String verseVideoDesignLabel(String name, String reference);

  /// No description provided for @verseVideoStyleField.
  ///
  /// In ar, this message translates to:
  /// **'حقل قمح'**
  String get verseVideoStyleField;

  /// No description provided for @verseVideoStyleMilkyWay.
  ///
  /// In ar, this message translates to:
  /// **'ليل وبحيرة'**
  String get verseVideoStyleMilkyWay;

  /// No description provided for @verseVideoStyleLoneTree.
  ///
  /// In ar, this message translates to:
  /// **'شجرة وضباب'**
  String get verseVideoStyleLoneTree;

  /// No description provided for @verseVideoStyleValley.
  ///
  /// In ar, this message translates to:
  /// **'وادي أخضر'**
  String get verseVideoStyleValley;

  /// No description provided for @verseVideoStyleSunset.
  ///
  /// In ar, this message translates to:
  /// **'غروب'**
  String get verseVideoStyleSunset;

  /// No description provided for @verseVideoStyleDunes.
  ///
  /// In ar, this message translates to:
  /// **'كثبان'**
  String get verseVideoStyleDunes;

  /// No description provided for @verseVideoStyleWaves.
  ///
  /// In ar, this message translates to:
  /// **'أمواج'**
  String get verseVideoStyleWaves;

  /// No description provided for @verseVideoStyleForest.
  ///
  /// In ar, this message translates to:
  /// **'غابة'**
  String get verseVideoStyleForest;

  /// No description provided for @verseVideoStylePeaks.
  ///
  /// In ar, this message translates to:
  /// **'قمم الثلج'**
  String get verseVideoStylePeaks;

  /// No description provided for @verseVideoStyleMeadow.
  ///
  /// In ar, this message translates to:
  /// **'زهور المساء'**
  String get verseVideoStyleMeadow;

  /// No description provided for @verseVideoStyleWaterfall.
  ///
  /// In ar, this message translates to:
  /// **'شلال'**
  String get verseVideoStyleWaterfall;

  /// No description provided for @verseVideoStylePalms.
  ///
  /// In ar, this message translates to:
  /// **'نخيل'**
  String get verseVideoStylePalms;

  /// No description provided for @verseVideoStyleStars.
  ///
  /// In ar, this message translates to:
  /// **'نجوم'**
  String get verseVideoStyleStars;

  /// No description provided for @verseVideoStyleSea.
  ///
  /// In ar, this message translates to:
  /// **'بحر'**
  String get verseVideoStyleSea;

  /// No description provided for @verseVideoStyleWindow.
  ///
  /// In ar, this message translates to:
  /// **'مشربية'**
  String get verseVideoStyleWindow;

  /// No description provided for @verseVideoStyleRosette.
  ///
  /// In ar, this message translates to:
  /// **'زليج'**
  String get verseVideoStyleRosette;

  /// No description provided for @verseVideoStyleDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم كامل'**
  String get verseVideoStyleDay;

  /// No description provided for @verseVideoStyleAurora.
  ///
  /// In ar, this message translates to:
  /// **'شفق'**
  String get verseVideoStyleAurora;

  /// No description provided for @verseVideoStyleLanterns.
  ///
  /// In ar, this message translates to:
  /// **'فوانيس'**
  String get verseVideoStyleLanterns;

  /// No description provided for @verseVideoStyleRain.
  ///
  /// In ar, this message translates to:
  /// **'مطر'**
  String get verseVideoStyleRain;

  /// No description provided for @verseVideoStyleMoon.
  ///
  /// In ar, this message translates to:
  /// **'قمر'**
  String get verseVideoStyleMoon;

  /// No description provided for @verseVideoStyleSilk.
  ///
  /// In ar, this message translates to:
  /// **'حرير'**
  String get verseVideoStyleSilk;

  /// No description provided for @verseVideoStyleGoldDust.
  ///
  /// In ar, this message translates to:
  /// **'غبار الذهب'**
  String get verseVideoStyleGoldDust;

  /// No description provided for @verseVideoStyleRipples.
  ///
  /// In ar, this message translates to:
  /// **'تموّجات'**
  String get verseVideoStyleRipples;

  /// No description provided for @verseVideoStyleJourney.
  ///
  /// In ar, this message translates to:
  /// **'رحلة الكلمة'**
  String get verseVideoStyleJourney;

  /// No description provided for @verseVideoStyleManuscript.
  ///
  /// In ar, this message translates to:
  /// **'مخطوطة'**
  String get verseVideoStyleManuscript;

  /// No description provided for @verseVideoStyleGoldLeaf.
  ///
  /// In ar, this message translates to:
  /// **'ماء الذهب'**
  String get verseVideoStyleGoldLeaf;

  /// No description provided for @verseVideoStyleOneWord.
  ///
  /// In ar, this message translates to:
  /// **'كلمة كلمة'**
  String get verseVideoStyleOneWord;

  /// No description provided for @verseVideoStyleCarved.
  ///
  /// In ar, this message translates to:
  /// **'نقش على الحجر'**
  String get verseVideoStyleCarved;

  /// No description provided for @verseVideoStyleNightInk.
  ///
  /// In ar, this message translates to:
  /// **'حبر الليل'**
  String get verseVideoStyleNightInk;

  /// No description provided for @verseVideoStyleBlossom.
  ///
  /// In ar, this message translates to:
  /// **'زهر الربيع'**
  String get verseVideoStyleBlossom;

  /// No description provided for @verseVideoStyleAutumn.
  ///
  /// In ar, this message translates to:
  /// **'خريف'**
  String get verseVideoStyleAutumn;

  /// No description provided for @verseVideoStyleLavender.
  ///
  /// In ar, this message translates to:
  /// **'لافندر'**
  String get verseVideoStyleLavender;

  /// No description provided for @verseVideoStyleSnowfield.
  ///
  /// In ar, this message translates to:
  /// **'أرض بيضاء'**
  String get verseVideoStyleSnowfield;

  /// No description provided for @verseVideoStyleOasis.
  ///
  /// In ar, this message translates to:
  /// **'واحة'**
  String get verseVideoStyleOasis;

  /// No description provided for @verseVideoStyleCloudSea.
  ///
  /// In ar, this message translates to:
  /// **'بحر السحاب'**
  String get verseVideoStyleCloudSea;

  /// No description provided for @verseVideoStyleMoonSea.
  ///
  /// In ar, this message translates to:
  /// **'قمر على البحر'**
  String get verseVideoStyleMoonSea;

  /// No description provided for @verseVideoStyleOlives.
  ///
  /// In ar, this message translates to:
  /// **'زيتون'**
  String get verseVideoStyleOlives;

  /// No description provided for @verseVideoStyleDuskDome.
  ///
  /// In ar, this message translates to:
  /// **'قبة وغروب'**
  String get verseVideoStyleDuskDome;

  /// No description provided for @verseVideoStyleCourtyard.
  ///
  /// In ar, this message translates to:
  /// **'صحن المسجد'**
  String get verseVideoStyleCourtyard;

  /// No description provided for @verseVideoStyleSunbeams.
  ///
  /// In ar, this message translates to:
  /// **'نور من النافذة'**
  String get verseVideoStyleSunbeams;

  /// No description provided for @verseVideoStyleWhiteMosque.
  ///
  /// In ar, this message translates to:
  /// **'مسجد أبيض'**
  String get verseVideoStyleWhiteMosque;

  /// No description provided for @verseVideoStyleArches.
  ///
  /// In ar, this message translates to:
  /// **'أروقة'**
  String get verseVideoStyleArches;

  /// No description provided for @verseVideoStyleDoorway.
  ///
  /// In ar, this message translates to:
  /// **'باب على الفجر'**
  String get verseVideoStyleDoorway;

  /// No description provided for @verseVideoStyleLamps.
  ///
  /// In ar, this message translates to:
  /// **'قناديل'**
  String get verseVideoStyleLamps;

  /// No description provided for @verseVideoStyleDesertMosque.
  ///
  /// In ar, this message translates to:
  /// **'مسجد الصحراء'**
  String get verseVideoStyleDesertMosque;

  /// No description provided for @verseVideoStyleClouds.
  ///
  /// In ar, this message translates to:
  /// **'سحاب'**
  String get verseVideoStyleClouds;

  /// No description provided for @verseVideoStyleFireflies.
  ///
  /// In ar, this message translates to:
  /// **'يراعات مضيئة'**
  String get verseVideoStyleFireflies;

  /// No description provided for @verseVideoStyleSnow.
  ///
  /// In ar, this message translates to:
  /// **'ثلج'**
  String get verseVideoStyleSnow;

  /// No description provided for @verseVideoStylePetals.
  ///
  /// In ar, this message translates to:
  /// **'بتلات'**
  String get verseVideoStylePetals;

  /// No description provided for @verseVideoStyleSkyLanterns.
  ///
  /// In ar, this message translates to:
  /// **'فوانيس طائرة'**
  String get verseVideoStyleSkyLanterns;

  /// No description provided for @verseVideoStyleGalaxy.
  ///
  /// In ar, this message translates to:
  /// **'مجرّة'**
  String get verseVideoStyleGalaxy;

  /// No description provided for @verseVideoStyleGlass.
  ///
  /// In ar, this message translates to:
  /// **'زجاج ملوّن'**
  String get verseVideoStyleGlass;

  /// No description provided for @verseVideoStyleGradient.
  ///
  /// In ar, this message translates to:
  /// **'ألوان سائلة'**
  String get verseVideoStyleGradient;

  /// No description provided for @verseVideoStyleMinimal.
  ///
  /// In ar, this message translates to:
  /// **'أبيض هادي'**
  String get verseVideoStyleMinimal;

  /// No description provided for @verseVideoStyleNeon.
  ///
  /// In ar, this message translates to:
  /// **'نيون'**
  String get verseVideoStyleNeon;

  /// No description provided for @verseVideoStyleEmerald.
  ///
  /// In ar, this message translates to:
  /// **'غلاف أخضر'**
  String get verseVideoStyleEmerald;

  /// No description provided for @verseVideoStyleSand.
  ///
  /// In ar, this message translates to:
  /// **'كتابة على الرمل'**
  String get verseVideoStyleSand;

  /// No description provided for @verseVideoMosques.
  ///
  /// In ar, this message translates to:
  /// **'مساجد'**
  String get verseVideoMosques;

  /// No description provided for @verseVideoAll.
  ///
  /// In ar, this message translates to:
  /// **'كل الأشكال'**
  String get verseVideoAll;

  /// No description provided for @shareCardFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إنشاء الصورة أو مشاركتها. حاول مرة أخرى.'**
  String get shareCardFailed;

  /// Phase 3 step 5; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن سورة بالاسم أو الرقم'**
  String get quranFilterHint;

  /// Phase 3 step 5; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد سورة مطابقة.'**
  String get quranFilterNone;

  /// UI revamp; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة للبحث في الآيات.'**
  String get quranSearchPrompt;

  /// The name of the app: the task switcher title and the About page.
  ///
  /// In ar, this message translates to:
  /// **'سكينة'**
  String get appName;

  /// Time left until the next prayer. [time] is a clock face (1:05:09) or words (ساعة و5 دقائق). Wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'بعد {time}'**
  String countdownIn(String time);

  /// Hours after بعد (genitive).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{ساعة} =2{ساعتين} few{{count} ساعات} other{{count} ساعة}}'**
  String durationHours(int count);

  /// Minutes after بعد (genitive).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{دقيقة} =2{دقيقتين} few{{count} دقائق} other{{count} دقيقة}}'**
  String durationMinutes(int count);

  /// No description provided for @durationJoin.
  ///
  /// In ar, this message translates to:
  /// **'{hours} و{minutes}'**
  String durationJoin(String hours, String minutes);

  /// No description provided for @durationUnderAMinute.
  ///
  /// In ar, this message translates to:
  /// **'أقل من دقيقة'**
  String get durationUnderAMinute;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات أخرى'**
  String get remindersMore;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get statusOn;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'متوقف'**
  String get statusOff;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الصلاة على النبي ﷺ'**
  String get salawatTitle;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل التذكيرات'**
  String get salawatSwitch;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات منتظمة خلال اليوم بحسب ساعة هاتفك.'**
  String get salawatIntro;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'نص التذكير'**
  String get salawatPreview;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'كم مرة'**
  String get salawatInterval;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{كل ساعة} =2{كل ساعتين} few{كل {count} ساعات} other{كل {count} ساعة}}'**
  String salawatEveryHours(int count);

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'خلال الفترة'**
  String get salawatWindow;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get timeFrom;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get timeTo;

  /// No description provided for @salawatSound.
  ///
  /// In ar, this message translates to:
  /// **'الصوت'**
  String get salawatSound;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'بدون تذكير مسبق'**
  String get salawatLeadNone;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن تكون النهاية بعد البداية.'**
  String get windowInvalid;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'أوقات الهدوء'**
  String get quietTitle;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل أوقات الهدوء'**
  String get quietSwitch;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لا تُرسَل تذكيرات الصلاة على النبي ﷺ في أوقات الهدوء. أما تذكيرات مواقيت الصلاة فتصل دائمًا.'**
  String get quietIntro;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تصل تذكيرات مواقيت الصلاة بلا صوت في أوقات الهدوء'**
  String get quietPrayersSilent;

  /// Phase 3 step 2; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا يوجد تذكير محجوب في اليومين القادمين.} =1{تذكير واحد في اليومين القادمين يقع في أوقات الهدوء ولن يُرسَل.} =2{تذكيران في اليومين القادمين يقعان في أوقات الهدوء ولن يُرسَلا.} few{{count} تذكيرات في اليومين القادمين تقع في أوقات الهدوء ولن تُرسَل.} other{{count} تذكيرًا في اليومين القادمين تقع في أوقات الهدوء ولن تُرسَل.}}'**
  String quietHeldBack(int count);

  /// Phase 3 step 3; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'حديث اليوم'**
  String get dailyHadithHeading;

  /// Phase 3 step 3; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'من تصنيف: {category}'**
  String dailyHadithFrom(String category);

  /// Phase 3 step 3; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر عرض حديث اليوم الآن.'**
  String get dailyHadithUnavailable;

  /// Phase 3 step 3; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'الاختيار من التصنيفات التي أفتحها'**
  String get dailyHadithRemember;

  /// Phase 3 step 3; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'وإلا فيُختار من التصنيفات الرئيسية كلها. تبقى هذه القائمة على هاتفك فقط.'**
  String get dailyHadithRememberHint;

  /// Home-screen widget, over a countdown to the next prayer; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{prayer} بعد'**
  String widgetPrayerIn(String prayer);

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'الإفطار بعد'**
  String get widgetIftarIn;

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي السحور بعد'**
  String get widgetSuhoorEndsIn;

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'حان الإفطار'**
  String get widgetIftarNow;

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'رمضان بعد'**
  String get widgetRamadanIn;

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{يوم واحد} =2{يومين} few{{count} أيام} other{{count} يومًا}}'**
  String widgetDaysLeft(int count);

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'عيد مبارك'**
  String get widgetEid;

  /// Ramadan home-screen widget; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{day} رمضان'**
  String widgetRamadanDay(int day);

  /// Home-screen widget: before the prayer after the next one. Phase 3 step 4; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'ثم'**
  String get widgetThen;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'الأذان'**
  String get remindersSoundAdhan;

  /// Adhan sounds, iOS only; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل الأذان كاملًا في التطبيق'**
  String get remindersFullAdhan;

  /// Adhan sounds, iOS only; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'صوت الإشعار نفسه مقطع قصير (الحد الأقصى لنظام آيفون نصف دقيقة). مع هذا الخيار، يُشغَّل الأذان كاملًا داخل التطبيق إذا كان مفتوحًا وقت التذكير، أو عند الضغط على الإشعار.'**
  String get remindersFullAdhanHint;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'صوت الأذان'**
  String get adhanTitle;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'اختر تسجيلًا للأذان لتذكير وقت كل صلاة. لا يُنزَّل إلا حين تطلب ذلك، ويبقى على هاتفك.'**
  String get adhanIntro;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'يُسمَع في تذكير وقت الصلاة فقط، لا في التذكير المبكر ولا الشروق ولا تذكير الصلاة على النبي.'**
  String get adhanPrayerOnly;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{mb} ميغابايت'**
  String adhanSize(String mb);

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل ({size})'**
  String adhanDownload(String size);

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التنزيل…'**
  String get adhanDownloading;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'استخدم هذا الأذان'**
  String get adhanUse;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'قيد الاستخدام'**
  String get adhanInUse;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'حذف الملف'**
  String get adhanDelete;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر التنزيل. تحقّق من اتصالك وحاول مرة أخرى.'**
  String get adhanFailedNetwork;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لم يكن الملف تسجيلًا صالحًا فلم يُحفَظ.'**
  String get adhanFailedFile;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر على هذا الهاتف استخدام التسجيل صوتًا للإشعار.'**
  String get adhanUnsupported;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'يمكن لهذا الهاتف تنزيل تسجيل وتشغيله هنا، لكن لا يمكن استخدامه صوتًا لتذكير الصلاة.'**
  String get adhanNoReminderSound;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تسجيلات الأذان'**
  String get adhanBrowseTile;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل'**
  String get adhanPlay;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get adhanStop;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'مستوى الصوت'**
  String get adhanVolume;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'التسجيلات من {source}. وحقوقها لأصحابها.'**
  String adhanSourceLine(String source);

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لتسمعه، ارجع واضغط «{test}».'**
  String adhanTestHint(String test);

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'اختر أذانًا'**
  String get adhanChooseTile;

  /// Adhan sounds; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لم يُختر'**
  String get adhanNoneChosen;

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'المنبّه قبل الفجر'**
  String get wakeUpHeading;

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'أيقظني قبل الفجر'**
  String get wakeUpSwitch;

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'يُسمَع تسجيلٌ في الوقت الذي تختاره لتكون مستيقظًا قبل الأذان. ويعمل حتى لو كانت التذكيرات صامتة.'**
  String get wakeUpHint;

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'{minutes, plural, few{قبل الفجر بـ {minutes} دقائق} many{قبل الفجر بـ {minutes} دقيقة} other{قبل الفجر بـ {minutes} دقيقة}}'**
  String wakeUpBefore(int minutes);

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'لمنبّه في وقته بالضبط، فعّل «{setting}» أعلاه.'**
  String wakeUpExactHint(String setting);

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'المنبّه قبل الفجر'**
  String get wakeUpChannel;

  /// Wake-up before Fajr and the spoken early reminders; wording for owner review.
  ///
  /// In ar, this message translates to:
  /// **'يقول التذكير المبكر إن الصلاة اقتربت، بتسجيل قصير.'**
  String get remindersNearHint;

  /// Settings: heading of a group of rows.
  ///
  /// In ar, this message translates to:
  /// **'اللغة والأرقام'**
  String get settingsLanguageHeading;

  /// Settings: heading of a group of rows.
  ///
  /// In ar, this message translates to:
  /// **'المصحف'**
  String get settingsMushafHeading;

  /// Settings: heading of a group of rows.
  ///
  /// In ar, this message translates to:
  /// **'الحفظ على الهاتف'**
  String get settingsStorageHeading;

  /// The greeting over the sky on the first screen after install.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بك في {appName}'**
  String onboardingWelcome(String appName);

  /// One line under the greeting.
  ///
  /// In ar, this message translates to:
  /// **'مواقيت صلاتك وأذكارك وحديث كل يوم، في مكان واحد.'**
  String get onboardingWelcomeLine;

  /// Where the user is in the first-run steps; the numbers are already localized.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {step} من {total}'**
  String onboardingStep(String step, String total);

  /// First-run step 1: setting the place.
  ///
  /// In ar, this message translates to:
  /// **'أين تصلّي؟'**
  String get onboardingPlaceTitle;

  /// Why the location permission is asked, before the system prompt.
  ///
  /// In ar, this message translates to:
  /// **'نحتاج موقعك لنحسب مواقيت الصلاة واتجاه القبلة بدقة حيث أنت. يُقرأ عند فتح التطبيق ليبقى صحيحًا إذا سافرت، ويبقى على هاتفك، ولا يُرسَل إلى أي مكان. وإن شئت فاختر مدينتك بنفسك.'**
  String get onboardingPlaceBody;

  /// First-run step 2: reminders.
  ///
  /// In ar, this message translates to:
  /// **'لا تفُتك صلاة'**
  String get onboardingRemindersTitle;

  /// Why the notification permission is asked, before the system prompt.
  ///
  /// In ar, this message translates to:
  /// **'سنذكّرك بكل صلاة عند دخول وقتها في {place}. لذلك نطلب إذنك بإرسال الإشعارات، ولن يصلك إلا ما تختاره هنا.'**
  String onboardingRemindersBody(String place);

  /// As onboardingRemindersBody, when the place has no name (read from the phone's location).
  ///
  /// In ar, this message translates to:
  /// **'سنذكّرك بكل صلاة عند دخول وقتها حيث أنت. لذلك نطلب إذنك بإرسال الإشعارات، ولن يصلك إلا ما تختاره هنا.'**
  String get onboardingRemindersBodyHere;

  /// Heading over today's five times on the reminders step.
  ///
  /// In ar, this message translates to:
  /// **'مواقيت اليوم'**
  String get onboardingTodayTimes;

  /// Switch: play an adhan with the prayer-time reminder.
  ///
  /// In ar, this message translates to:
  /// **'الأذان عند دخول الوقت'**
  String get onboardingAdhan;

  /// Under the adhan switch: which recording, and where to change it.
  ///
  /// In ar, this message translates to:
  /// **'أذان قصير بصوت {name}. تغيّره متى شئت من التذكيرات.'**
  String onboardingAdhanHint(String name);

  /// Switch: salawat reminders during the day.
  ///
  /// In ar, this message translates to:
  /// **'الصلاة على النبي ﷺ'**
  String get onboardingSalawat;

  /// Under the salawat switch.
  ///
  /// In ar, this message translates to:
  /// **'تذكير لطيف كل ساعتين خلال النهار.'**
  String get onboardingSalawatHint;

  /// Under the exact timing switch (Android): what happens next.
  ///
  /// In ar, this message translates to:
  /// **'ليصل كل تذكير في دقيقته. سيفتح أندرويد صفحة «المنبهات والتذكيرات» لتسمح به.'**
  String get onboardingExactHint;

  /// Main button of the reminders step: asks for the notification permission and saves the choices.
  ///
  /// In ar, this message translates to:
  /// **'شغّل التذكيرات'**
  String get onboardingTurnOn;

  /// Shown when the notification permission was refused.
  ///
  /// In ar, this message translates to:
  /// **'لم يُسمح بالإشعارات، فلن تصلك التذكيرات. يمكنك تشغيلها لاحقًا من «{prayerTab}» ثم «{reminders}».'**
  String onboardingRefused(String prayerTab, String reminders);

  /// No description provided for @ramadanPrepTitle.
  ///
  /// In ar, this message translates to:
  /// **'تجهيزات رمضان'**
  String get ramadanPrepTitle;

  /// No description provided for @imsakiyaTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإمساكية'**
  String get imsakiyaTitle;

  /// No description provided for @qadaTitle.
  ///
  /// In ar, this message translates to:
  /// **'قضاء الصيام'**
  String get qadaTitle;

  /// No description provided for @ramadanBagTitle.
  ///
  /// In ar, this message translates to:
  /// **'شنطة رمضان'**
  String get ramadanBagTitle;

  /// No description provided for @qadaEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم تحدّد بعد'**
  String get qadaEmptyTitle;

  /// No description provided for @qadaEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'إن كان عليك أيام من رمضان فاتتك، سجّلها هنا وسنعدّها معك يومًا بيوم.'**
  String get qadaEmptyBody;

  /// No description provided for @qadaHowMany.
  ///
  /// In ar, this message translates to:
  /// **'كم يومًا عليك؟'**
  String get qadaHowMany;

  /// No description provided for @qadaOther.
  ///
  /// In ar, this message translates to:
  /// **'عدد آخر'**
  String get qadaOther;

  /// No description provided for @qadaNotSure.
  ///
  /// In ar, this message translates to:
  /// **'لست متأكدًا؟ اختر تقريبًا، ويمكنك تعديله لاحقًا.'**
  String get qadaNotSure;

  /// No description provided for @qadaSaveDays.
  ///
  /// In ar, this message translates to:
  /// **'احفظ {count, plural, =1{يومًا واحدًا} =2{يومين} few{{count} أيام} many{{count} يومًا} other{{count} يوم}}'**
  String qadaSaveDays(int count);

  /// No description provided for @qadaNothingOwed.
  ///
  /// In ar, this message translates to:
  /// **'لا شيء عليّ · أخفِ هذا'**
  String get qadaNothingOwed;

  /// No description provided for @qadaOwedLabel.
  ///
  /// In ar, this message translates to:
  /// **'ما زال عليك'**
  String get qadaOwedLabel;

  /// No description provided for @qadaDaysCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{يوم واحد} =2{يومان} few{{count} أيام} many{{count} يومًا} other{{count} يوم}}'**
  String qadaDaysCount(int count);

  /// No description provided for @qadaProgress.
  ///
  /// In ar, this message translates to:
  /// **'تم {done} من {total}'**
  String qadaProgress(int done, int total);

  /// No description provided for @qadaMarkToday.
  ///
  /// In ar, this message translates to:
  /// **'صمتُ اليوم يوم قضاء'**
  String get qadaMarkToday;

  /// No description provided for @qadaMarkedToday.
  ///
  /// In ar, this message translates to:
  /// **'سُجّل اليوم'**
  String get qadaMarkedToday;

  /// No description provided for @qadaUndo.
  ///
  /// In ar, this message translates to:
  /// **'سجّلتَ بالخطأ؟ أزِل يومًا'**
  String get qadaUndo;

  /// No description provided for @qadaAdvice.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =1{على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له يوم واحد.} =2{على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له يومان.} few{على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له {days} أيام.} many{على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له {days} يومًا.} other{على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له {days} يوم.}}'**
  String qadaAdvice(int days);

  /// No description provided for @qadaTotalTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأيام التي كانت عليك'**
  String get qadaTotalTitle;

  /// No description provided for @qadaTotalHint.
  ///
  /// In ar, this message translates to:
  /// **'إن تذكّرت عددًا آخر، عدّله هنا.'**
  String get qadaTotalHint;

  /// No description provided for @qadaIncrease.
  ///
  /// In ar, this message translates to:
  /// **'زيادة يوم'**
  String get qadaIncrease;

  /// No description provided for @qadaDecrease.
  ///
  /// In ar, this message translates to:
  /// **'إنقاص يوم'**
  String get qadaDecrease;

  /// No description provided for @qadaRecentTitle.
  ///
  /// In ar, this message translates to:
  /// **'آخر الأيام المسجّلة'**
  String get qadaRecentTitle;

  /// No description provided for @qadaFinished.
  ///
  /// In ar, this message translates to:
  /// **'أتممتَ أيام القضاء'**
  String get qadaFinished;

  /// No description provided for @qadaOtherTitle.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأيام'**
  String get qadaOtherTitle;

  /// No description provided for @qadaSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الحفظ. حاول مرة أخرى.'**
  String get qadaSaveFailed;

  /// No description provided for @qadaUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'عدّاد القضاء غير متاح الآن.'**
  String get qadaUnavailable;

  /// No description provided for @greetingTitle.
  ///
  /// In ar, this message translates to:
  /// **'كروت التهنئة'**
  String get greetingTitle;

  /// No description provided for @greetingHubHint.
  ///
  /// In ar, this message translates to:
  /// **'كارت باسمك لأهلك وأصحابك.'**
  String get greetingHubHint;

  /// No description provided for @greetingEntryRamadan.
  ///
  /// In ar, this message translates to:
  /// **'هنّئ أحبابك برمضان'**
  String get greetingEntryRamadan;

  /// No description provided for @greetingEntryEid.
  ///
  /// In ar, this message translates to:
  /// **'هنّئ أحبابك بالعيد'**
  String get greetingEntryEid;

  /// No description provided for @greetingEntryHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر كارتًا واكتب اسمك وشاركه.'**
  String get greetingEntryHint;

  /// No description provided for @greetingRamadanKareem.
  ///
  /// In ar, this message translates to:
  /// **'رمضان كريم'**
  String get greetingRamadanKareem;

  /// No description provided for @greetingRamadanMubarak.
  ///
  /// In ar, this message translates to:
  /// **'رمضان مبارك'**
  String get greetingRamadanMubarak;

  /// No description provided for @greetingEveryYear.
  ///
  /// In ar, this message translates to:
  /// **'كل عام وأنتم بخير'**
  String get greetingEveryYear;

  /// No description provided for @greetingEidMubarak.
  ///
  /// In ar, this message translates to:
  /// **'عيد مبارك'**
  String get greetingEidMubarak;

  /// No description provided for @greetingEidSaid.
  ///
  /// In ar, this message translates to:
  /// **'عيد سعيد'**
  String get greetingEidSaid;

  /// No description provided for @greetingLineRamadan.
  ///
  /// In ar, this message translates to:
  /// **'كل عام وأنتم بخير'**
  String get greetingLineRamadan;

  /// No description provided for @greetingLineEid.
  ///
  /// In ar, this message translates to:
  /// **'كل عام وأنتم بخير'**
  String get greetingLineEid;

  /// No description provided for @greetingTo.
  ///
  /// In ar, this message translates to:
  /// **'إلى {name}'**
  String greetingTo(String name);

  /// No description provided for @greetingFrom.
  ///
  /// In ar, this message translates to:
  /// **'من {name}'**
  String greetingFrom(String name);

  /// No description provided for @greetingToHint.
  ///
  /// In ar, this message translates to:
  /// **'إلى (اختياري)'**
  String get greetingToHint;

  /// No description provided for @greetingFromHint.
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get greetingFromHint;

  /// No description provided for @greetingStory.
  ///
  /// In ar, this message translates to:
  /// **'ستوري'**
  String get greetingStory;

  /// No description provided for @greetingPost.
  ///
  /// In ar, this message translates to:
  /// **'منشور'**
  String get greetingPost;

  /// No description provided for @greetingShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get greetingShare;

  /// No description provided for @greetingDesignLabel.
  ///
  /// In ar, this message translates to:
  /// **'شكل الكارت: {design}، {words}'**
  String greetingDesignLabel(String design, String words);

  /// No description provided for @greetingDesignLanterns.
  ///
  /// In ar, this message translates to:
  /// **'فوانيس'**
  String get greetingDesignLanterns;

  /// No description provided for @greetingDesignArches.
  ///
  /// In ar, this message translates to:
  /// **'أقواس الفجر'**
  String get greetingDesignArches;

  /// No description provided for @greetingDesignTent.
  ///
  /// In ar, this message translates to:
  /// **'خيامية'**
  String get greetingDesignTent;

  /// No description provided for @greetingDesignCrescent.
  ///
  /// In ar, this message translates to:
  /// **'هلال ذهبي'**
  String get greetingDesignCrescent;

  /// No description provided for @greetingDesignGlass.
  ///
  /// In ar, this message translates to:
  /// **'زجاج معشّق'**
  String get greetingDesignGlass;

  /// No description provided for @greetingDesignSunset.
  ///
  /// In ar, this message translates to:
  /// **'غروب المدينة'**
  String get greetingDesignSunset;

  /// No description provided for @greetingDesignIvory.
  ///
  /// In ar, this message translates to:
  /// **'خطوط ذهبية'**
  String get greetingDesignIvory;

  /// No description provided for @greetingDesignLight.
  ///
  /// In ar, this message translates to:
  /// **'دائرة نور'**
  String get greetingDesignLight;

  /// No description provided for @ramadanLightsTitle.
  ///
  /// In ar, this message translates to:
  /// **'زينة رمضان'**
  String get ramadanLightsTitle;

  /// No description provided for @ramadanLightsHint.
  ///
  /// In ar, this message translates to:
  /// **'فوانيس وأنوار في الشاشة الرئيسية من قبل رمضان إلى أيام العيد.'**
  String get ramadanLightsHint;

  /// No description provided for @ramadanStartTitle.
  ///
  /// In ar, this message translates to:
  /// **'متى أول أيام رمضان عندك؟'**
  String get ramadanStartTitle;

  /// No description provided for @ramadanStartHint.
  ///
  /// In ar, this message translates to:
  /// **'قد يختلف اليوم من بلد إلى بلد.'**
  String get ramadanStartHint;

  /// No description provided for @ramadanStartConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get ramadanStartConfirm;

  /// No description provided for @ramadanStartSaved.
  ///
  /// In ar, this message translates to:
  /// **'رمضان يبدأ {day}. يمكنك تغييره من إعدادات التاريخ الهجري.'**
  String ramadanStartSaved(String day);

  /// No description provided for @ramadanRemindersTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات رمضان'**
  String get ramadanRemindersTitle;

  /// No description provided for @ramadanIftarSwitch.
  ///
  /// In ar, this message translates to:
  /// **'قبل الإفطار'**
  String get ramadanIftarSwitch;

  /// No description provided for @ramadanIftarHint.
  ///
  /// In ar, this message translates to:
  /// **'{minutes, plural, few{قبل المغرب بـ {minutes} دقائق} many{قبل المغرب بـ {minutes} دقيقة} other{قبل المغرب بـ {minutes} دقيقة}}'**
  String ramadanIftarHint(int minutes);

  /// No description provided for @ramadanSuhoorSwitch.
  ///
  /// In ar, this message translates to:
  /// **'قبل نهاية السحور'**
  String get ramadanSuhoorSwitch;

  /// No description provided for @ramadanSuhoorHint.
  ///
  /// In ar, this message translates to:
  /// **'في الوقت الذي تختاره قبل الفجر'**
  String get ramadanSuhoorHint;

  /// No description provided for @ramadanRemindersFooter.
  ///
  /// In ar, this message translates to:
  /// **'تأتي في أيام رمضان فقط، حسب مواقيت مكانك.'**
  String get ramadanRemindersFooter;

  /// No description provided for @ramadanExactHint.
  ///
  /// In ar, this message translates to:
  /// **'قد يتأخر التذكير قليلًا. ليصلك في دقيقته، فعّل «{setting}» في صفحة التذكيرات.'**
  String ramadanExactHint(String setting);

  /// No description provided for @qadaReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير هادئ'**
  String get qadaReminderTitle;

  /// No description provided for @qadaReminderBody.
  ///
  /// In ar, this message translates to:
  /// **'افتح التطبيق لتحديث عدّادك.'**
  String get qadaReminderBody;

  /// No description provided for @qadaReminderSwitch.
  ///
  /// In ar, this message translates to:
  /// **'ذكّرني (اختياري)'**
  String get qadaReminderSwitch;

  /// No description provided for @qadaReminderHint.
  ///
  /// In ar, this message translates to:
  /// **'تذكير هادئ مرة في الأسبوع، يوم الجمعة الساعة 5 مساءً. لا يذكر سبب العدّاد.'**
  String get qadaReminderHint;

  /// No description provided for @qadaReminderProblem.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تشغيل التذكير. تأكد أن الإشعارات مسموح بها للتطبيق.'**
  String get qadaReminderProblem;

  /// No description provided for @qadaDayUnit.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{{count} يوم} =2{{count} يومين} few{{count} أيام} many{{count} يومًا} other{{count} يوم}}'**
  String qadaDayUnit(int count);

  /// No description provided for @imsakiyaHeading.
  ///
  /// In ar, this message translates to:
  /// **'رمضان {year} هـ'**
  String imsakiyaHeading(String year);

  /// No description provided for @imsakiyaApprox.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد تقريبية'**
  String get imsakiyaApprox;

  /// No description provided for @imsakiyaColDay.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get imsakiyaColDay;

  /// No description provided for @imsakiyaColDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get imsakiyaColDate;

  /// No description provided for @imsakiyaColFajr.
  ///
  /// In ar, this message translates to:
  /// **'الفجر'**
  String get imsakiyaColFajr;

  /// No description provided for @imsakiyaColFajrSub.
  ///
  /// In ar, this message translates to:
  /// **'آخر سحور'**
  String get imsakiyaColFajrSub;

  /// No description provided for @imsakiyaColMaghrib.
  ///
  /// In ar, this message translates to:
  /// **'المغرب'**
  String get imsakiyaColMaghrib;

  /// No description provided for @imsakiyaColMaghribSub.
  ///
  /// In ar, this message translates to:
  /// **'الإفطار'**
  String get imsakiyaColMaghribSub;

  /// No description provided for @imsakiyaShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة كصورة'**
  String get imsakiyaShare;

  /// No description provided for @imsakiyaFooter.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد تقريبية، راجع مواعيد مدينتك'**
  String get imsakiyaFooter;

  /// No description provided for @imsakiyaNeedsPlace.
  ///
  /// In ar, this message translates to:
  /// **'حدّد مدينتك أولًا من قسم مواقيت الصلاة، وبعدها يُحسب الجدول على جهازك.'**
  String get imsakiyaNeedsPlace;

  /// No description provided for @imsakiyaUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حساب الجدول لهذا المكان أو هذه السنة.'**
  String get imsakiyaUnavailable;

  /// No description provided for @imsakiyaShareFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّرت مشاركة الصورة. حاول مرة أخرى.'**
  String get imsakiyaShareFailed;

  /// No description provided for @imsakiyaCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'الموقع الحالي'**
  String get imsakiyaCurrentLocation;

  /// No description provided for @bagPickerTitle.
  ///
  /// In ar, this message translates to:
  /// **'ماذا ستضع في شنطتك؟'**
  String get bagPickerTitle;

  /// No description provided for @bagPickerBody.
  ///
  /// In ar, this message translates to:
  /// **'اختر من عادة إلى ثلاث عادات. كلما فعلتها امتلأت الشنطة.'**
  String get bagPickerBody;

  /// No description provided for @bagHabitWird.
  ///
  /// In ar, this message translates to:
  /// **'ورد يومي من القرآن'**
  String get bagHabitWird;

  /// No description provided for @bagHabitWirdHint.
  ///
  /// In ar, this message translates to:
  /// **'علّم عندما تنتهي من وردك'**
  String get bagHabitWirdHint;

  /// No description provided for @bagHabitPrayers.
  ///
  /// In ar, this message translates to:
  /// **'الصلوات الخمس'**
  String get bagHabitPrayers;

  /// No description provided for @bagHabitPrayersHint.
  ///
  /// In ar, this message translates to:
  /// **'تُسجَّل من صفحة الصلاة'**
  String get bagHabitPrayersHint;

  /// No description provided for @bagHabitAdhkar.
  ///
  /// In ar, this message translates to:
  /// **'أذكار الصباح والمساء'**
  String get bagHabitAdhkar;

  /// No description provided for @bagHabitAdhkarHint.
  ///
  /// In ar, this message translates to:
  /// **'علّم عندما تنتهي منها'**
  String get bagHabitAdhkarHint;

  /// No description provided for @bagStart.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{هيا نبدأ · عادة واحدة} =2{هيا نبدأ · عادتان} few{هيا نبدأ · {count} عادات} many{هيا نبدأ · {count} عادة} other{هيا نبدأ · {count} عادة}}'**
  String bagStart(int count);

  /// No description provided for @bagSave.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{حفظ · عادة واحدة} =2{حفظ · عادتان} few{حفظ · {count} عادات} many{حفظ · {count} عادة} other{حفظ · {count} عادة}}'**
  String bagSave(int count);

  /// No description provided for @bagFilled.
  ///
  /// In ar, this message translates to:
  /// **'امتلأت الشنطة {percent}٪'**
  String bagFilled(int percent);

  /// No description provided for @bagDaysToRamadan.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{باقٍ يوم واحد على رمضان} =2{باقٍ يومان على رمضان} few{باقٍ {count} أيام على رمضان} many{باقٍ {count} يومًا على رمضان} other{باقٍ {count} يوم على رمضان}}'**
  String bagDaysToRamadan(int count);

  /// No description provided for @bagStreakLabel.
  ///
  /// In ar, this message translates to:
  /// **'متتالية'**
  String get bagStreakLabel;

  /// No description provided for @bagToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get bagToday;

  /// No description provided for @bagOneTapEach.
  ///
  /// In ar, this message translates to:
  /// **'لمسة واحدة لكل عادة'**
  String get bagOneTapEach;

  /// No description provided for @bagDone.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get bagDone;

  /// No description provided for @bagTapWhenDone.
  ///
  /// In ar, this message translates to:
  /// **'المس عند الانتهاء'**
  String get bagTapWhenDone;

  /// No description provided for @bagPrayersSoFar.
  ///
  /// In ar, this message translates to:
  /// **'{count} من 5 حتى الآن'**
  String bagPrayersSoFar(int count);

  /// No description provided for @bagPrayersAll.
  ///
  /// In ar, this message translates to:
  /// **'سُجّلت الصلوات الخمس'**
  String get bagPrayersAll;

  /// No description provided for @bagGentle.
  ///
  /// In ar, this message translates to:
  /// **'فاتك يوم؟ لا بأس. ما في الشنطة لا يضيع.'**
  String get bagGentle;

  /// No description provided for @bagEdit.
  ///
  /// In ar, this message translates to:
  /// **'تغيير العادات'**
  String get bagEdit;

  /// No description provided for @bagSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الحفظ. حاول مرة أخرى.'**
  String get bagSaveFailed;

  /// No description provided for @bagUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الشنطة الآن.'**
  String get bagUnavailable;

  /// No description provided for @hubSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'كل ما هنا اختياري، خذ ما يناسبك.'**
  String get hubSubtitle;

  /// No description provided for @hubDaysIn.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{رمضان بعد يوم واحد} =2{رمضان بعد يومين} few{رمضان بعد {count} أيام} many{رمضان بعد {count} يومًا} other{رمضان بعد {count} يوم}}'**
  String hubDaysIn(int count);

  /// No description provided for @hubChipActive.
  ///
  /// In ar, this message translates to:
  /// **'نشطة'**
  String get hubChipActive;

  /// No description provided for @hubChipStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get hubChipStart;

  /// No description provided for @hubChipReady.
  ///
  /// In ar, this message translates to:
  /// **'جاهزة'**
  String get hubChipReady;

  /// No description provided for @hubChipDone.
  ///
  /// In ar, this message translates to:
  /// **'أُنجز'**
  String get hubChipDone;

  /// No description provided for @hubBagIdle.
  ///
  /// In ar, this message translates to:
  /// **'اختر عادات صغيرة'**
  String get hubBagIdle;

  /// No description provided for @hubQadaIdle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل أيام القضاء'**
  String get hubQadaIdle;

  /// No description provided for @homeBadge.
  ///
  /// In ar, this message translates to:
  /// **'جديد · تجهيزات رمضان'**
  String get homeBadge;

  /// No description provided for @homeTagline.
  ///
  /// In ar, this message translates to:
  /// **'ثلاث عادات صغيرة من الآن، تصل رمضان وأنت مستعد.'**
  String get homeTagline;

  /// No description provided for @homeCta.
  ///
  /// In ar, this message translates to:
  /// **'جهّز شنطتك'**
  String get homeCta;

  /// No description provided for @khatmaTitle.
  ///
  /// In ar, this message translates to:
  /// **'الختمة'**
  String get khatmaTitle;

  /// No description provided for @khatmaStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ ختمة'**
  String get khatmaStart;

  /// No description provided for @khatmaStartHint.
  ///
  /// In ar, this message translates to:
  /// **'حدّد المدة، ونقسّم لك الورد على الأيام'**
  String get khatmaStartHint;

  /// No description provided for @khatmaNew.
  ///
  /// In ar, this message translates to:
  /// **'ختمة جديدة'**
  String get khatmaNew;

  /// No description provided for @khatmaList.
  ///
  /// In ar, this message translates to:
  /// **'الختمات'**
  String get khatmaList;

  /// No description provided for @khatmaName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get khatmaName;

  /// No description provided for @khatmaNameHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمًا للختمة'**
  String get khatmaNameHint;

  /// No description provided for @khatmaNameRamadan.
  ///
  /// In ar, this message translates to:
  /// **'ختمة رمضان'**
  String get khatmaNameRamadan;

  /// No description provided for @khatmaNameMine.
  ///
  /// In ar, this message translates to:
  /// **'ختمتي'**
  String get khatmaNameMine;

  /// No description provided for @khatmaNameFamily.
  ///
  /// In ar, this message translates to:
  /// **'ختمة العائلة'**
  String get khatmaNameFamily;

  /// No description provided for @khatmaDailyWird.
  ///
  /// In ar, this message translates to:
  /// **'وردك كل يوم'**
  String get khatmaDailyWird;

  /// No description provided for @khatmaPageUnit.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, few{صفحات} other{صفحة}}'**
  String khatmaPageUnit(int count);

  /// No description provided for @khatmaPages.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{صفحة واحدة} =2{صفحتان} few{{count} صفحات} other{{count} صفحة}}'**
  String khatmaPages(int count);

  /// No description provided for @khatmaAboutJuz.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{نحو جزء} =2{نحو جزأين} other{نحو {count} أجزاء}}'**
  String khatmaAboutJuz(int count);

  /// No description provided for @khatmaPlanRamadan.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get khatmaPlanRamadan;

  /// No description provided for @khatmaPlanTwice.
  ///
  /// In ar, this message translates to:
  /// **'مرتان في رمضان'**
  String get khatmaPlanTwice;

  /// No description provided for @khatmaPlanOther.
  ///
  /// In ar, this message translates to:
  /// **'مدة أخرى'**
  String get khatmaPlanOther;

  /// No description provided for @khatmaWhen.
  ///
  /// In ar, this message translates to:
  /// **'الموعد'**
  String get khatmaWhen;

  /// No description provided for @khatmaStarts.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ'**
  String get khatmaStarts;

  /// No description provided for @khatmaEnds.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي'**
  String get khatmaEnds;

  /// No description provided for @khatmaDays.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{يوم واحد} =2{يومان} few{{count} أيام} many{{count} يومًا} other{{count} يوم}}'**
  String khatmaDays(int count);

  /// No description provided for @khatmaInDays.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{آخر يوم} =1{بعد يوم} =2{بعد يومين} few{بعد {count} أيام} many{بعد {count} يومًا} other{بعد {count} يوم}}'**
  String khatmaInDays(int count);

  /// No description provided for @khatmaFrom.
  ///
  /// In ar, this message translates to:
  /// **'البداية'**
  String get khatmaFrom;

  /// No description provided for @khatmaFromStart.
  ///
  /// In ar, this message translates to:
  /// **'من الفاتحة'**
  String get khatmaFromStart;

  /// No description provided for @khatmaFromLast.
  ///
  /// In ar, this message translates to:
  /// **'من آخر قراءة'**
  String get khatmaFromLast;

  /// No description provided for @khatmaPageAt.
  ///
  /// In ar, this message translates to:
  /// **'ص {page}'**
  String khatmaPageAt(int page);

  /// No description provided for @khatmaByPrayer.
  ///
  /// In ar, this message translates to:
  /// **'قسّم الورد على الصلوات'**
  String get khatmaByPrayer;

  /// No description provided for @khatmaAfterPrayer.
  ///
  /// In ar, this message translates to:
  /// **'{pages} بعد كل صلاة'**
  String khatmaAfterPrayer(String pages);

  /// No description provided for @khatmaToday.
  ///
  /// In ar, this message translates to:
  /// **'ورد اليوم'**
  String get khatmaToday;

  /// No description provided for @khatmaReadOf.
  ///
  /// In ar, this message translates to:
  /// **'{read} من {total}'**
  String khatmaReadOf(int read, int total);

  /// No description provided for @khatmaJuzOf.
  ///
  /// In ar, this message translates to:
  /// **'{count} من 30 جزءًا'**
  String khatmaJuzOf(int count);

  /// No description provided for @khatmaContinue.
  ///
  /// In ar, this message translates to:
  /// **'تابع القراءة · ص {page}'**
  String khatmaContinue(int page);

  /// No description provided for @khatmaContinueShort.
  ///
  /// In ar, this message translates to:
  /// **'تابع القراءة'**
  String get khatmaContinueShort;

  /// No description provided for @khatmaStartsWhen.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ {when}'**
  String khatmaStartsWhen(String when);

  /// No description provided for @khatmaWirdDone.
  ///
  /// In ar, this message translates to:
  /// **'أتممت ورد اليوم'**
  String get khatmaWirdDone;

  /// No description provided for @khatmaOthers.
  ///
  /// In ar, this message translates to:
  /// **'ختمات أخرى'**
  String get khatmaOthers;

  /// No description provided for @khatmaOngoing.
  ///
  /// In ar, this message translates to:
  /// **'جارية'**
  String get khatmaOngoing;

  /// No description provided for @khatmaCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة'**
  String get khatmaCompleted;

  /// No description provided for @khatmaActive.
  ///
  /// In ar, this message translates to:
  /// **'النشطة'**
  String get khatmaActive;

  /// No description provided for @khatmaListFooter.
  ///
  /// In ar, this message translates to:
  /// **'النشطة هي التي تظهر في الرئيسية. يمكنك متابعة 5 ختمات في وقت واحد.'**
  String get khatmaListFooter;

  /// No description provided for @khatmaNoneCompleted.
  ///
  /// In ar, this message translates to:
  /// **'لم تكتمل ختمة بعد'**
  String get khatmaNoneCompleted;

  /// No description provided for @khatmaMakeActive.
  ///
  /// In ar, this message translates to:
  /// **'اجعلها النشطة'**
  String get khatmaMakeActive;

  /// No description provided for @khatmaOptions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات الختمة'**
  String get khatmaOptions;

  /// No description provided for @khatmaRename.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الاسم'**
  String get khatmaRename;

  /// No description provided for @khatmaChangeEnd.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الموعد'**
  String get khatmaChangeEnd;

  /// No description provided for @khatmaReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى صفحة…'**
  String get khatmaReached;

  /// No description provided for @khatmaReachedHint.
  ///
  /// In ar, this message translates to:
  /// **'كل الصفحات حتى هذه الصفحة تُحسب مقروءة'**
  String get khatmaReachedHint;

  /// No description provided for @khatmaPageRange.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقمًا من 1 إلى 604'**
  String get khatmaPageRange;

  /// No description provided for @khatmaDelete.
  ///
  /// In ar, this message translates to:
  /// **'احذف الختمة'**
  String get khatmaDelete;

  /// No description provided for @khatmaDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف «{name}»؟'**
  String khatmaDeleteTitle(String name);

  /// No description provided for @khatmaDeleteBody.
  ///
  /// In ar, this message translates to:
  /// **'يُحذف تقدّمك فيها، ولا يمكن التراجع عنه.'**
  String get khatmaDeleteBody;

  /// No description provided for @khatmaSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ'**
  String get khatmaSave;

  /// No description provided for @khatmaMissed.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{فاتك يوم واحد} =2{فاتك يومان} few{فاتك {count} أيام} many{فاتك {count} يومًا} other{فاتك {count} يوم}}'**
  String khatmaMissed(int count);

  /// No description provided for @khatmaOverdue.
  ///
  /// In ar, this message translates to:
  /// **'انتهى الموعد وما زالت هناك صفحات'**
  String get khatmaOverdue;

  /// No description provided for @khatmaAdjustTitle.
  ///
  /// In ar, this message translates to:
  /// **'هل نضبط الورد؟'**
  String get khatmaAdjustTitle;

  /// No description provided for @khatmaAdjustBody.
  ///
  /// In ar, this message translates to:
  /// **'لا بأس، اختر ما يناسبك.'**
  String get khatmaAdjustBody;

  /// No description provided for @khatmaSpread.
  ///
  /// In ar, this message translates to:
  /// **'وزّع الباقي على الأيام'**
  String get khatmaSpread;

  /// No description provided for @khatmaSpreadHint.
  ///
  /// In ar, this message translates to:
  /// **'{pages} في اليوم · الموعد نفسه'**
  String khatmaSpreadHint(String pages);

  /// No description provided for @khatmaExtend.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{مدّ الموعد يومًا} =2{مدّ الموعد يومين} few{مدّ الموعد {count} أيام} many{مدّ الموعد {count} يومًا} other{مدّ الموعد {count} يوم}}'**
  String khatmaExtend(int count);

  /// No description provided for @khatmaExtendHint.
  ///
  /// In ar, this message translates to:
  /// **'{pages} في اليوم'**
  String khatmaExtendHint(String pages);

  /// No description provided for @khatmaDone.
  ///
  /// In ar, this message translates to:
  /// **'تمّت الختمة'**
  String get khatmaDone;

  /// No description provided for @khatmaTook.
  ///
  /// In ar, this message translates to:
  /// **'في {days}'**
  String khatmaTook(String days);

  /// No description provided for @khatmaBackHome.
  ///
  /// In ar, this message translates to:
  /// **'ارجع إلى الرئيسية'**
  String get khatmaBackHome;

  /// No description provided for @khatmaLimit.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك متابعة 5 ختمات في وقت واحد. أكمل واحدة أو احذفها أولًا.'**
  String get khatmaLimit;

  /// No description provided for @khatmaSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الحفظ. حاول مرة أخرى.'**
  String get khatmaSaveFailed;

  /// No description provided for @khatmaUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح ختماتك الآن.'**
  String get khatmaUnavailable;

  /// No description provided for @khatmaWeekLetters.
  ///
  /// In ar, this message translates to:
  /// **'س,ح,ن,ث,ر,خ,ج'**
  String get khatmaWeekLetters;

  /// No description provided for @khatmaLeft.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{بقيت صفحة واحدة} =2{بقيت صفحتان} few{بقيت {count} صفحات} other{بقيت {count} صفحة}}'**
  String khatmaLeft(int count);

  /// No description provided for @khatmaYourPlace.
  ///
  /// In ar, this message translates to:
  /// **'وردك عند ص {page}'**
  String khatmaYourPlace(int page);

  /// No description provided for @khatmaReachedHere.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى هنا في ختمتي'**
  String get khatmaReachedHere;

  /// No description provided for @khatmaGoToPlace.
  ///
  /// In ar, this message translates to:
  /// **'اذهب إلى ص {page}'**
  String khatmaGoToPlace(int page);

  /// No description provided for @khatmaFocus.
  ///
  /// In ar, this message translates to:
  /// **'قراءة بلا أزرار'**
  String get khatmaFocus;

  /// No description provided for @khatmaShowBar.
  ///
  /// In ar, this message translates to:
  /// **'أظهر الأزرار'**
  String get khatmaShowBar;

  /// No description provided for @khatmaOk.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get khatmaOk;

  /// No description provided for @khatmaAnas.
  ///
  /// In ar, this message translates to:
  /// **'عن ثابت قال: كَانَ أَنَسٌ إِذَا خَتَمَ الْقُرْآنَ جَمَعَ وَلَدَهُ وَأَهْلَ بَيْتِهِ فَدَعَا لَهُمْ'**
  String get khatmaAnas;

  /// No description provided for @khatmaAnasSource.
  ///
  /// In ar, this message translates to:
  /// **'رواه الدارمي (3517) موقوفًا على أنس بن مالك رضي الله عنه، وصححه ابن حجر.'**
  String get khatmaAnasSource;

  /// No description provided for @khatmaJumpTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى ص {page}؟'**
  String khatmaJumpTitle(int page);

  /// No description provided for @khatmaJumpBody.
  ///
  /// In ar, this message translates to:
  /// **'تُضاف {pages} إلى ما قرأته اليوم.'**
  String khatmaJumpBody(String pages);

  /// No description provided for @khatmaJumpEnds.
  ///
  /// In ar, this message translates to:
  /// **'وبها تكتمل الختمة، ولا يمكن التراجع عن ذلك.'**
  String get khatmaJumpEnds;

  /// No description provided for @khatmaJumpYes.
  ///
  /// In ar, this message translates to:
  /// **'نعم، أضفها'**
  String get khatmaJumpYes;

  /// No description provided for @khatmaGo.
  ///
  /// In ar, this message translates to:
  /// **'تابع'**
  String get khatmaGo;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
