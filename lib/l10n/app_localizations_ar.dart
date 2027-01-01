// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'الأحاديث النبوية';

  @override
  String get homeIntro => 'تصفّح الأحاديث حسب التصنيف، أو ابحث بكلمة.';

  @override
  String get mainCategories => 'التصنيفات الرئيسية';

  @override
  String get noCategories => 'لا توجد تصنيفات';

  @override
  String get categoryUnavailable => 'هذا التصنيف غير متوفر';

  @override
  String get allHadithsInCategory => 'جميع الأحاديث في هذا التصنيف';

  @override
  String tileSemantics(String title, String count) {
    return '$title، $count';
  }

  @override
  String get noHadithsInCategory => 'لا توجد أحاديث في هذا التصنيف';

  @override
  String get errorNoConnection => 'لا يوجد اتصال بالإنترنت';

  @override
  String get errorTimeout => 'انتهت مهلة الاتصال بالخادم';

  @override
  String get errorServer => 'حدث خطأ في الخادم، حاول مرة أخرى لاحقًا';

  @override
  String get errorNotFound => 'هذا المحتوى غير متوفر';

  @override
  String get errorParse => 'تعذّر قراءة البيانات المستلمة';

  @override
  String get errorUnexpected => 'حدث خطأ غير متوقع';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get shareHadith => 'مشاركة الحديث';

  @override
  String get share => 'مشاركة';

  @override
  String get explanation => 'الشرح';

  @override
  String get benefits => 'الفوائد';

  @override
  String get wordMeanings => 'معاني الكلمات';

  @override
  String get sources => 'المصادر';

  @override
  String get sourceCredit => 'المصدر: HadeethEnc.com';

  @override
  String get searchHint => 'ابحث في الأحاديث';

  @override
  String get searchClear => 'مسح';

  @override
  String get searchPrompt => 'اكتب كلمة أو عبارة للبحث في نصوص الأحاديث.';

  @override
  String searchTooShort(int min) {
    return 'اكتب $min أحرف على الأقل.';
  }

  @override
  String searchNoResults(String query) {
    return 'لا توجد نتائج لـ «$query»';
  }

  @override
  String searchTruncated(int count) {
    return 'تُعرض أول $count نتيجة فقط. حدّد بحثك للحصول على نتائج أدق.';
  }

  @override
  String searchResultCount(int count) {
    return '$count نتيجة';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'لغة الجهاز';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'حسب الجهاز';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get textSize => 'حجم النص';

  @override
  String get textSizeSmaller => 'تصغير النص';

  @override
  String get textSizeLarger => 'تكبير النص';

  @override
  String get textSizeSample => 'عَنْ أَبِي هُرَيْرَةَ رَضِيَ اللهُ عَنْهُ';

  @override
  String get aboutTitle => 'المصادر والحقوق';

  @override
  String get aboutContentHeading => 'المحتوى';

  @override
  String get aboutContentBody =>
      'الأحاديث وشروحها وترجماتها من موقع HadeethEnc.com، وتُعرض كما نُشرت دون تعديل.';

  @override
  String get aboutAdhkarBody =>
      'الأذكار من كتاب «حصن المسلم» لسعيد بن علي بن وهف القحطاني، بنصّها كما نُشرت، عن مجموعتَي بيانات مفتوحتين برخصة MIT: «Morning-And-Evening-Adhkar-DB» لأذكار الصباح والمساء مع تخريجها وفضلها وترجمتها، و«Islamic-Pro Azkar API» لأذكار بعد الصلاة والنوم والاستيقاظ. والذكر في السبحة (التسبيح والتحميد والتكبير والتهليل بعد الصلاة) من صحيح مسلم (٥٩٧).';

  @override
  String get aboutFontsHeading => 'الخطوط';

  @override
  String get rateApp => 'قيّم سكينة';

  @override
  String get aboutFontsBody =>
      'خط Cairo وخط Amiri، برخصة SIL Open Font License 1.1.';

  @override
  String get updateRequiredTitle => 'التحديث مطلوب';

  @override
  String get updateRequiredBody =>
      'لم يعد هذا الإصدار من سكينة مدعومًا. حدّث التطبيق من المتجر لتكمل استخدامه.';

  @override
  String get updateRequiredButton => 'حدّث الآن';

  @override
  String get aboutPrivacyHeading => 'الخصوصية';

  @override
  String get aboutPrivacyBody =>
      'لا يجمع التطبيق أي بيانات شخصية. يحتاج إلى الإنترنت لتحميل المحتوى، ويحفظ على جهازك نسخًا مما فتحته لتقرأه دون اتصال، ويمكنك إيقاف ذلك أو مسحه من الإعدادات.';

  @override
  String get offlineCopies => 'القراءة دون اتصال';

  @override
  String get offlineCopiesHint =>
      'احتفظ على هذا الجهاز بالأحاديث التي فتحتها لتقرأها دون إنترنت.';

  @override
  String get clearSavedCopies => 'مسح النسخ المحفوظة';

  @override
  String get savedCopiesCleared => 'تم مسح النسخ المحفوظة';

  @override
  String get digitsHeading => 'الأرقام';

  @override
  String get digitsAutomatic => 'حسب اللغة';

  @override
  String get digitsArabicIndic => 'الأرقام العربية الهندية (٠١٢٣)';

  @override
  String get digitsWestern => 'الأرقام الغربية (0123)';

  @override
  String get ayahMarkerStyleHeading => 'علامة الآية';

  @override
  String get ayahMarkerStyleRosette => 'الوردة الذهبية (الافتراضي)';

  @override
  String get ayahMarkerStyleMushafGlyph => 'رسم مصحفي (أميري)';

  @override
  String get ayahMarkerStyleScheherazadeColor => 'رسم مصحفي ملوّن (شهرزاد)';

  @override
  String get ayahMarkerStyleMushafFont =>
      'زخرفة مصحف المدينة (خط مجمع الملك فهد)';

  @override
  String get mushafLayoutStyleHeading => 'تخطيط الصفحة';

  @override
  String get mushafLayoutStyleMadinah15 => '١٥ سطرًا كمصحف المدينة (الافتراضي)';

  @override
  String get mushafLayoutStyleFlowing => 'فقرة متصلة';

  @override
  String get surahHeaderStyleHeading => 'عنوان السورة (في الفقرة المتصلة)';

  @override
  String get surahHeaderStyleMadinah => 'زخرفة مصحف المدينة (الافتراضي)';

  @override
  String get surahHeaderStyleBanner => 'لوحة بسيطة';

  @override
  String get navHadiths => 'الأحاديث';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navQuran => 'المصحف';

  @override
  String get navPrayer => 'الصلاة';

  @override
  String get navMore => 'المزيد';

  @override
  String get adhkarTitle => 'الأذكار';

  @override
  String get moreAdhkarBlurb => 'الصباح والمساء والنوم وبعد الصلاة';

  @override
  String get adhkarMorning => 'أذكار الصباح';

  @override
  String get adhkarEvening => 'أذكار المساء';

  @override
  String get adhkarAfterPrayer => 'أذكار بعد الصلاة';

  @override
  String get adhkarSleep => 'أذكار النوم';

  @override
  String get adhkarWaking => 'أذكار الاستيقاظ';

  @override
  String get adhkarNow => 'وقتها الآن';

  @override
  String get adhkarAll => 'كل الأذكار';

  @override
  String get adhkarStart => 'ابدأ';

  @override
  String get adhkarContinue => 'أكمل';

  @override
  String get adhkarRestart => 'ابدأ من جديد';

  @override
  String get adhkarFinish => 'تمّ';

  @override
  String adhkarProgress(Object done, Object total) {
    return '$done من $total';
  }

  @override
  String adhkarCountLabel(Object count, Object said) {
    return 'التكرار $said من $count';
  }

  @override
  String get adhkarTapHint => 'المس للعدّ';

  @override
  String adhkarRepeat(Object count) {
    return 'التكرار: $count';
  }

  @override
  String get adhkarVirtue => 'الفضل';

  @override
  String get adhkarReference => 'التخريج';

  @override
  String adhkarDoneTitle(Object category) {
    return 'أتممت $category';
  }

  @override
  String get adhkarNext => 'الذكر التالي';

  @override
  String get adhkarPrevious => 'الذكر السابق';

  @override
  String adhkarPosition(Object index, Object total) {
    return 'الذكر $index من $total';
  }

  @override
  String get adhkarSource =>
      'المصدر: كتاب «حصن المسلم» لسعيد بن علي بن وهف القحطاني.';

  @override
  String get adhkarLoadFailed => 'تعذّر فتح الأذكار.';

  @override
  String get adhkarRetry => 'حاول مرة أخرى';

  @override
  String get moreToolsHeading => 'أدواتك';

  @override
  String get moreAppHeading => 'التطبيق';

  @override
  String get moreRamadanHeading => 'رمضان';

  @override
  String get tipNext => 'التالي';

  @override
  String get tipDone => 'فهمت';

  @override
  String get tipSkip => 'تخطّي';

  @override
  String get tipKhatmaTitle => 'الختمة';

  @override
  String get tipKhatmaBody => 'حدّد المدة، ويحسب لك التطبيق ورد كل يوم.';

  @override
  String get tipRecitationTitle => 'القرّاء والتحميل';

  @override
  String get tipRecitationBody =>
      'اختر القارئ، وحمّل تلاوته لتسمعها بلا إنترنت.';

  @override
  String get tipRiwayatTitle => 'ورش وقالون';

  @override
  String get tipRiwayatBody =>
      'غيّر الرواية من هنا. الكلمات الملوّنة هي مواضع الاختلاف عن حفص، والمسها لتسمع الفرق.';

  @override
  String get tipShareTitle => 'شارك الآية صورة';

  @override
  String get tipShareBody => 'اضغط مطوّلًا على الآية، ثم اختر «مشاركة الآيات».';

  @override
  String get tipQadaBody => 'سجّل الأيام التي عليك، وعلّم كل يوم تصومه.';

  @override
  String get tipGreetingsBody =>
      'اختر الشكل والعبارة، واكتب اسمك، ثم شارك الكارت.';

  @override
  String get moreTasbeehBlurb => 'عُدّ بهدف أو بدون هدف';

  @override
  String get moreTrackerBlurb => 'علّم صلوات اليوم';

  @override
  String get moreFavoritesBlurb => 'الأحاديث التي حفظتها';

  @override
  String get navigationLabel => 'الأقسام الرئيسية';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get comingSoonBody => 'هذا القسم قيد الإعداد وليس متاحًا بعد.';

  @override
  String get prayerTimesTitle => 'مواقيت الصلاة';

  @override
  String get prayerSetupTitle => 'حدّد موقعك';

  @override
  String get prayerSetupBody =>
      'تعتمد مواقيت الصلاة على مكانك. اختر طريقة تحديده.';

  @override
  String get useMyLocation => 'استخدم موقعي';

  @override
  String get chooseCity => 'اختر مدينة';

  @override
  String get locationExplainTitle => 'استخدام موقعك؟';

  @override
  String get locationExplainBody =>
      'يقرأ التطبيق موقعك الآن، ثم عند فتحه، لحساب مواقيت الصلاة في مكانك فقط. لا يُتتبَّع ولا يُشارك، ويُحفظ تقريبًا إلى نحو كيلومتر. يمكنك إيقاف التحديث من الإعدادات، أو اختيار مدينة بدلًا من ذلك.';

  @override
  String get followPlaceTitle => 'تحديث الموقع تلقائيًا';

  @override
  String get followPlaceHint =>
      'عند فتح التطبيق، لتبقى المواقيت والقبلة صحيحة إذا سافرت.';

  @override
  String get followPlaceAsk => 'هل نحدّث المواقيت إذا سافرت؟';

  @override
  String get followPlaceAskBody =>
      'يقرأ التطبيق موقعك عند فتحه فقط، ويحدّث المواقيت والقبلة إذا تغيّر مكانك. يبقى الموقع على هاتفك، ويمكنك إيقاف ذلك من الإعدادات.';

  @override
  String get followPlaceYes => 'حدّثها تلقائيًا';

  @override
  String get followPlaceNo => 'لا، شكرًا';

  @override
  String get placeUpdated => 'تم تحديث المواقيت حسب موقعك';

  @override
  String get continueAction => 'متابعة';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get locating => 'جارٍ تحديد موقعك…';

  @override
  String get locationDenied =>
      'لم يُمنح إذن الموقع. يمكنك المحاولة مرة أخرى أو اختيار مدينة.';

  @override
  String get locationNeedsSettings =>
      'إذن الموقع متوقف لهذا التطبيق. افتح الإعدادات للسماح به، أو اختر مدينة.';

  @override
  String get locationServiceDisabled =>
      'خدمة الموقع متوقفة على هذا الجهاز. شغّلها أو اختر مدينة.';

  @override
  String get locationTimeout =>
      'تعذّر تحديد موقعك في الوقت المناسب. حاول مرة أخرى أو اختر مدينة.';

  @override
  String get locationUnavailable =>
      'موقعك غير متاح الآن. حاول مرة أخرى أو اختر مدينة.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get cityPickerTitle => 'اختر مدينة';

  @override
  String get citySearchHint => 'ابحث عن مدينة';

  @override
  String cityNoResults(String query) {
    return 'لا توجد مدينة تطابق «$query»';
  }

  @override
  String get currentLocation => 'الموقع الحالي';

  @override
  String get changeLocation => 'تغيير الموقع';

  @override
  String get nextPrayerLabel => 'الصلاة التالية';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get methodHeading => 'طريقة الحساب';

  @override
  String get methodEgyptian => 'الهيئة المصرية العامة للمساحة';

  @override
  String get methodUmmAlQura => 'جامعة أم القرى، مكة المكرمة';

  @override
  String get methodMuslimWorldLeague => 'رابطة العالم الإسلامي';

  @override
  String get methodKarachi => 'جامعة العلوم الإسلامية، كراتشي';

  @override
  String get methodNorthAmerica => 'الجمعية الإسلامية لأمريكا الشمالية';

  @override
  String methodAngles(String fajr, String isha) {
    return 'الفجر $fajr°، العشاء $isha°';
  }

  @override
  String methodInterval(String fajr, String minutes) {
    return 'الفجر $fajr°، العشاء بعد المغرب بـ $minutes دقيقة';
  }

  @override
  String get methodAutoCountry => 'اختيرت تلقائيًا لبلدك';

  @override
  String get methodAutoGeneral =>
      'لا تتوفر بعدُ طريقة خاصة ببلدك، لذلك استُخدمت الطريقة العامة';

  @override
  String get methodByYou => 'اخترتَها أنت';

  @override
  String get prayerDisclaimer =>
      'المواقيت محسوبة وقد تختلف بضع دقائق عن مسجدك أو الجهة الرسمية في بلدك.';

  @override
  String get calculationFailed => 'تعذّر حساب المواقيت لهذا المكان.';

  @override
  String get aboutPlacesHeading => 'الأماكن';

  @override
  String get aboutPlacesBody =>
      'أسماء المدن ومواقعها ومناطقها الزمنية: GeoNames (geonames.org) برخصة CC BY 4.0. حدود الدول: Natural Earth (ملكية عامة). تُحسب مواقيت الصلاة على جهازك بمكتبة adhan_dart (رخصة MIT).';

  @override
  String get aboutPrivacyLocation =>
      'إذا اخترت «استخدم موقعي» يُقرأ موقعك حينها، ثم عند فتح التطبيق ما دام التحديث التلقائي مفعّلًا، ولا يُقرأ والتطبيق مغلق. ويُحفظ على هذا الجهاز تقريبًا إلى نحو كيلومتر ولا يُرسَل إلى أي جهة. واختيار مدينة لا يحتاج إلى أي إذن.';

  @override
  String get hijriHeading => 'التاريخ الهجري';

  @override
  String get hijriReferenceUmmAlQura => 'أم القرى (السعودية)';

  @override
  String get hijriReferenceUmmAlQuraNote =>
      'التقويم الرسمي في السعودية، من جداول منشورة.';

  @override
  String get hijriReferenceFcna => 'المجلس الفقهي لأمريكا الشمالية (حسابي)';

  @override
  String get hijriReferenceFcnaNote =>
      'محسوب من ولادة الهلال. لم يُتحقق منه بعدُ بجدول رسمي.';

  @override
  String get hijriAdjustHeading => 'التصحيح بالأيام';

  @override
  String get hijriAdjustHint =>
      'استخدمه لمتابعة إعلان بلدك. قد يختلف التقويم المحسوب مسبقًا بيوم عن إعلان رؤية الهلال.';

  @override
  String get hijriAdjustMinus2 => 'قبل بيومين';

  @override
  String get hijriAdjustMinus1 => 'قبل بيوم';

  @override
  String get hijriAdjustNone => 'بلا تصحيح';

  @override
  String get hijriAdjustPlus1 => 'بعد بيوم';

  @override
  String get hijriAdjustPlus2 => 'بعد يومين';

  @override
  String get hijriYearSuffix => 'هـ';

  @override
  String get hijriChangesAtMaghrib => 'يتغير التاريخ الهجري عند المغرب.';

  @override
  String get hijriMonth1 => 'محرم';

  @override
  String get hijriMonth2 => 'صفر';

  @override
  String get hijriMonth3 => 'ربيع الأول';

  @override
  String get hijriMonth4 => 'ربيع الآخر';

  @override
  String get hijriMonth5 => 'جمادى الأولى';

  @override
  String get hijriMonth6 => 'جمادى الآخرة';

  @override
  String get hijriMonth7 => 'رجب';

  @override
  String get hijriMonth8 => 'شعبان';

  @override
  String get hijriMonth9 => 'رمضان';

  @override
  String get hijriMonth10 => 'شوال';

  @override
  String get hijriMonth11 => 'ذو القعدة';

  @override
  String get hijriMonth12 => 'ذو الحجة';

  @override
  String get gregMonth1 => 'يناير';

  @override
  String get gregMonth2 => 'فبراير';

  @override
  String get gregMonth3 => 'مارس';

  @override
  String get gregMonth4 => 'أبريل';

  @override
  String get gregMonth5 => 'مايو';

  @override
  String get gregMonth6 => 'يونيو';

  @override
  String get gregMonth7 => 'يوليو';

  @override
  String get gregMonth8 => 'أغسطس';

  @override
  String get gregMonth9 => 'سبتمبر';

  @override
  String get gregMonth10 => 'أكتوبر';

  @override
  String get gregMonth11 => 'نوفمبر';

  @override
  String get gregMonth12 => 'ديسمبر';

  @override
  String get weekday1 => 'الاثنين';

  @override
  String get weekday2 => 'الثلاثاء';

  @override
  String get weekday3 => 'الأربعاء';

  @override
  String get weekday4 => 'الخميس';

  @override
  String get weekday5 => 'الجمعة';

  @override
  String get weekday6 => 'السبت';

  @override
  String get weekday7 => 'الأحد';

  @override
  String get qiblaHeading => 'القبلة';

  @override
  String qiblaBearing(String degrees) {
    return '$degrees° من الشمال الحقيقي مع عقارب الساعة';
  }

  @override
  String qiblaDistance(String km) {
    return 'نحو $km كم إلى الكعبة';
  }

  @override
  String get qiblaHere => 'أنت عند الكعبة.';

  @override
  String get qiblaNote =>
      'هذا هو الاتجاه على الخريطة (الشمال الحقيقي) وليس قراءة بوصلة. بوصلة الهاتف تشير إلى الشمال المغناطيسي، وقد يختلف عنه بعدة درجات أو أكثر بحسب مكانك.';

  @override
  String get qiblaDetails => 'تفاصيل الاتجاه والبوصلة';

  @override
  String get qiblaNeedsPlace => 'حدّد موقعك أولًا لمعرفة اتجاه القبلة.';

  @override
  String get compassN => 'الشمال';

  @override
  String get compassNE => 'الشمال الشرقي';

  @override
  String get compassE => 'الشرق';

  @override
  String get compassSE => 'الجنوب الشرقي';

  @override
  String get compassS => 'الجنوب';

  @override
  String get compassSW => 'الجنوب الغربي';

  @override
  String get compassW => 'الغرب';

  @override
  String get compassNW => 'الشمال الغربي';

  @override
  String get compassUse => 'استخدم البوصلة';

  @override
  String get compassStop => 'إيقاف البوصلة';

  @override
  String get compassStarting => 'جارٍ قراءة البوصلة…';

  @override
  String get compassUnavailable =>
      'لا يتوفر في هذا الهاتف حسّاس بوصلة أو تعذّرت قراءته. يظل الاتجاه المعروض أعلاه صالحًا.';

  @override
  String get compassModelExpired =>
      'بيانات التصحيح المغناطيسي قديمة. حدّث التطبيق لاستخدام البوصلة. يظل الاتجاه المعروض أعلاه صالحًا.';

  @override
  String get compassInterference =>
      'حرّك الهاتف ببطء على شكل الرقم ٨ لضبط البوصلة. إن لم تنضبط فابتعد عن أي معدن أو مغناطيس أو انزع غطاء الهاتف.';

  @override
  String get compassCalibrate =>
      'إذا اهتز السهم فحرّك الهاتف ببطء على شكل الرقم ٨.';

  @override
  String get compassHoldFlat =>
      'أمسك الهاتف أفقيًا وحافته العلوية للأمام، أو رأسيًا وظهره للأمام.';

  @override
  String compassTurnRight(String degrees) {
    return 'استدر يمينًا $degrees°';
  }

  @override
  String compassTurnLeft(String degrees) {
    return 'استدر يسارًا $degrees°';
  }

  @override
  String get compassAligned => 'أنت متجه نحو القبلة';

  @override
  String compassCorrection(String degrees) {
    return 'التصحيح من الشمال المغناطيسي إلى الحقيقي: $degrees°';
  }

  @override
  String get compassPrivacy =>
      'تستخدم البوصلة حسّاسات الحركة في الهاتف ما دامت قيد التشغيل فقط. لا يُخزَّن شيء ولا يُرسَل.';

  @override
  String get compassUnreliable => 'البوصلة تحتاج إلى ضبط';

  @override
  String reminderNow(String prayer) {
    return 'حان وقت صلاة $prayer';
  }

  @override
  String get reminderSunriseNow => 'الشروق الآن';

  @override
  String get reminderTestTitle => 'تذكير تجريبي';

  @override
  String get reminderTestBody => 'هكذا ستظهر تذكيرات الصلاة.';

  @override
  String get reminderChannelSoundVibrate => 'تذكيرات الصلاة';

  @override
  String get reminderChannelSound => 'تذكيرات الصلاة (دون اهتزاز)';

  @override
  String get reminderChannelVibrate => 'تذكيرات الصلاة (صامتة مع اهتزاز)';

  @override
  String get reminderChannelSilent => 'تذكيرات الصلاة (صامتة)';

  @override
  String get reminderChannelDescription => 'إشعارات عند أوقات الصلاة';

  @override
  String get remindersHeading => 'التذكيرات';

  @override
  String get remindersSwitch => 'ذكّرني عند أوقات الصلاة';

  @override
  String get remindersOff => 'التذكيرات متوقفة.';

  @override
  String get remindersExplainTitle => 'السماح بالإشعارات؟';

  @override
  String get remindersExplainBody =>
      'لتذكيرك عند أوقات الصلاة يحتاج التطبيق إلى عرض الإشعارات. تُجهَّز التذكيرات على جهازك، ولا يُرسَل شيء إلى أي جهة، ولا تتضمن موقعك أبدًا.';

  @override
  String get remindersDenied =>
      'الإشعارات متوقفة لهذا التطبيق، لذلك لن تظهر التذكيرات. افتح الإعدادات للسماح بها.';

  @override
  String get remindersNeedPlace =>
      'حدّد موقعك أولًا ليعرف التطبيق أوقات الصلاة.';

  @override
  String get remindersWhich => 'أي الأوقات';

  @override
  String get remindersLead => 'قبل الوقت بـ';

  @override
  String get remindersLeadNone => 'عند دخول الوقت';

  @override
  String get remindersSound => 'الصوت';

  @override
  String get remindersSoundSystem => 'صوت إشعارات الهاتف';

  @override
  String get remindersSoundSilent => 'صامت';

  @override
  String get remindersVibrate => 'الاهتزاز';

  @override
  String get remindersTest => 'إرسال تذكير تجريبي';

  @override
  String get remindersTiming =>
      'عند إيقاف التوقيت الدقيق قد يتأخر النظام في إيصال التذكير، وأحيانًا حتى ساعة، عندما يوفّر الهاتف الطاقة.';

  @override
  String get remindersFailed =>
      'تعذّرت جدولة بعض التذكيرات. ستُعاد المحاولة عند فتح التطبيق.';

  @override
  String remindersNext(String prayer, String time) {
    return 'التذكير التالي: $prayer، $time';
  }

  @override
  String reminderSoon(int minutes, String prayer) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'صلاة $prayer بعد $minutes دقيقة',
      many: 'صلاة $prayer بعد $minutes دقيقة',
      few: 'صلاة $prayer بعد $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String reminderSunriseSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'الشروق بعد $minutes دقيقة',
      many: 'الشروق بعد $minutes دقيقة',
      few: 'الشروق بعد $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String remindersLeadMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'قبل $minutes دقيقة',
      many: 'قبل $minutes دقيقة',
      few: 'قبل $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String remindersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تذكير مجدول',
      many: '$count تذكيرًا مجدولًا',
      few: '$count تذكيرات مجدولة',
      two: 'تذكيران مجدولان',
      one: 'تذكير واحد مجدول',
      zero: 'لا توجد تذكيرات مجدولة',
    );
    return '$_temp0';
  }

  @override
  String get remindersExact => 'التوقيت الدقيق';

  @override
  String get remindersExactHint =>
      'يطلب من أندرويد إيصال كل تذكير في وقته. يحتاج هذا إلى إذن «المنبهات والتذكيرات» لهذا التطبيق، ومن دونه قد تتأخر التذكيرات.';

  @override
  String get remindersExactExplainTitle => 'السماح بالتوقيت الدقيق؟';

  @override
  String get remindersExactExplainBody =>
      'من دونه قد يتأخر أندرويد في إيصال التذكير، وأحيانًا حتى ساعة، عندما يوفّر الهاتف الطاقة. معه يستطيع أندرويد إيصال التذكيرات في وقتها. الشاشة التالية هي صفحة إعدادات أندرويد الخاصة بهذا الإذن. إن لم تسمح به تبقى التذكيرات تعمل لكنها قد تتأخر.';

  @override
  String get remindersExactMissing =>
      'التوقيت الدقيق غير مسموح لهذا التطبيق، لذلك قد تتأخر التذكيرات. افتح الإعدادات للسماح بـ«المنبهات والتذكيرات».';

  @override
  String get trackerTitle => 'متابع الصلاة';

  @override
  String get trackerIntro =>
      'علّم على الصلوات التي صلّيتها. يبقى هذا على هاتفك فقط.';

  @override
  String get trackerToday => 'اليوم';

  @override
  String trackerCount(String count, String total) {
    return 'صلّيت $count من $total';
  }

  @override
  String get trackerSaveFailed =>
      'تعذّر حفظ هذا التغيير فأُلغي. حاول مرة أخرى.';

  @override
  String get trackerUnavailable =>
      'التخزين غير متاح على هذا الهاتف، لذلك لا يمكن استخدام المتابع.';

  @override
  String get trackerDelete => 'حذف بيانات المتابع';

  @override
  String get trackerDeleteTitle => 'حذف كل بيانات المتابع؟';

  @override
  String get trackerDeleteBody =>
      'يزيل هذا كل صلاة معلَّمة من هذا الهاتف، ولا يمكن التراجع عنه.';

  @override
  String get trackerDeleteConfirm => 'حذف';

  @override
  String trackerDayLabel(String day, String count, String total) {
    return '$day، صلّيت $count من $total';
  }

  @override
  String trackerNow(Object prayer) {
    return 'الآن: $prayer';
  }

  @override
  String get trackerAccepted => 'تقبّل الله منك';

  @override
  String trackerPrayerLabel(Object prayer, Object time) {
    return '$prayer، $time';
  }

  @override
  String get trackerOptions => 'خيارات';

  @override
  String get trackerPreviousMonth => 'الشهر السابق';

  @override
  String get trackerNextMonth => 'الشهر التالي';

  @override
  String get homeChoosePlace => 'اختر مدينتك لتظهر هنا مواقيت الصلاة.';

  @override
  String get homeChoosePlaceAction => 'اختر المدينة';

  @override
  String homeNextLabel(Object countdown, Object prayer, Object time) {
    return '$prayer الساعة $time، $countdown';
  }

  @override
  String homeAdhkarCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذكرًا',
      few: '$count أذكار',
      two: 'ذكران',
      one: 'ذكر واحد',
    );
    return '$_temp0';
  }

  @override
  String homeAdhkarSaid(Object done, Object total) {
    return 'قلت $done من $total';
  }

  @override
  String get homeAdhkarDone => 'أتممتها اليوم';

  @override
  String get homeReadHadith => 'اقرأ الحديث وشرحه';

  @override
  String get homeToolsLabel => 'أدوات';

  @override
  String get tasbeehTitle => 'السبحة';

  @override
  String get tasbeehHint =>
      'المس الشاشة في أي مكان للعدّ. يُحفظ العدد على هذا الهاتف.';

  @override
  String tasbeehCountLabel(Object count) {
    return 'العدد $count';
  }

  @override
  String tasbeehOfTarget(Object target) {
    return 'من $target';
  }

  @override
  String tasbeehDhikrSource(Object number) {
    return 'رواه مسلم ($number)';
  }

  @override
  String get tasbeehTapHint => 'المس للعدّ';

  @override
  String get tasbeehTargetHeading => 'الهدف';

  @override
  String get tasbeehNoTarget => 'بلا هدف';

  @override
  String tasbeehRounds(Object rounds) {
    return 'الدورات المكتملة: $rounds';
  }

  @override
  String get tasbeehTargetReached => 'اكتمل الهدف';

  @override
  String get tasbeehUndo => 'تراجع عن الأخيرة';

  @override
  String get tasbeehReset => 'تصفير';

  @override
  String get tasbeehResetTitle => 'تصفير العدّاد؟';

  @override
  String get tasbeehResetBody => 'يعود العدد إلى الصفر.';

  @override
  String get tasbeehSaveFailed =>
      'تعذّر حفظ العدد على هذا الهاتف. يمكنك متابعة العدّ لكنه قد يضيع عند إغلاق التطبيق.';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get favoriteAdd => 'إضافة إلى المفضلة';

  @override
  String get favoriteRemove => 'إزالة من المفضلة';

  @override
  String get favoritesEmpty =>
      'لا توجد أحاديث في المفضلة بعد. افتح حديثًا والمس علامة الحفظ لتبقيه هنا.';

  @override
  String favoritesFallbackTitle(Object id) {
    return 'حديث $id';
  }

  @override
  String get favoritesClear => 'مسح المفضلة';

  @override
  String get favoritesClearTitle => 'إزالة كل المفضلة؟';

  @override
  String get favoritesClearBody =>
      'يزيل هذا القائمة من هذا الهاتف، ولا تتأثر الأحاديث نفسها.';

  @override
  String get favoritesClearConfirm => 'إزالة';

  @override
  String get deleteAllHeading => 'بياناتك';

  @override
  String get deleteAllBody =>
      'كل ما يحفظه التطبيق عنك موجود على هذا الهاتف: موقعك واختيارات الصلاة والتذكيرات والمتابع والعدّاد والمفضلة والنسخ المحفوظة وهذه الإعدادات.';

  @override
  String get deleteAllButton => 'حذف كل بياناتي';

  @override
  String get deleteAllTitle => 'حذف كل بياناتك؟';

  @override
  String get deleteAllConfirmBody =>
      'يزيل هذا كل ما سبق من هذا الهاتف ويلغي التذكيرات المجدولة، ولا يمكن التراجع عنه.';

  @override
  String get deleteAllConfirm => 'حذف الكل';

  @override
  String get deleteAllDone => 'حُذفت كل بياناتك.';

  @override
  String get deleteAllPartial => 'تعذّر حذف بعض بياناتك. حاول مرة أخرى.';

  @override
  String get aboutUserDataBody =>
      'موقعك والتذكيرات والمتابع والعدّاد والمفضلة محفوظة على هذا الهاتف فقط ولا تُرسل إلى أي جهة. يمكنك حذفها من الإعدادات ثم حذف كل بياناتي.';

  @override
  String get aboutCompassHeading => 'البوصلة';

  @override
  String get aboutCompassBody =>
      'يستخدم التصحيح من الشمال المغناطيسي إلى الشمال الحقيقي النموذج المغناطيسي العالمي 2025 (الإدارة الوطنية للمحيطات والغلاف الجوي الأمريكية والمسح الجيولوجي البريطاني)، ويُحسب على جهازك.';

  @override
  String get quranUnavailable =>
      'نص القرآن الكريم غير مضمَّن في هذا الإصدار بعد.';

  @override
  String get quranContinue => 'متابعة القراءة';

  @override
  String quranContinueAt(Object sura, Object verse) {
    return '$sura، الآية $verse';
  }

  @override
  String get quranBookmarks => 'العلامات';

  @override
  String get quranNoBookmarks =>
      'لا توجد علامات بعد. في السورة، اضغط مطولًا على آية لوضع علامة عليها.';

  @override
  String get quranSearchHint => 'البحث في القرآن';

  @override
  String get quranSearchTooShort => 'اكتب حرفين على الأقل.';

  @override
  String quranSearchCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'وُجدت $count آية',
      few: 'وُجدت $count آيات',
      two: 'وُجدت آيتان',
      one: 'وُجدت آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get quranNoResults => 'لا توجد آية مطابقة.';

  @override
  String get quranJump => 'الانتقال إلى آية';

  @override
  String get quranJumpSura => 'رقم السورة (١ إلى ١١٤)';

  @override
  String get quranJumpVerseLabel => 'رقم الآية';

  @override
  String quranJumpVerse(Object max) {
    return 'رقم الآية (١ إلى $max)';
  }

  @override
  String get quranGo => 'انتقال';

  @override
  String quranVerses(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String quranVerseLabel(Object number) {
    return 'الآية $number';
  }

  @override
  String quranSuraTitle(Object name) {
    return 'سورة $name';
  }

  @override
  String quranJuz(Object number) {
    return 'الجزء $number';
  }

  @override
  String quranPage(Object number) {
    return 'صفحة $number';
  }

  @override
  String get quranBookmarkAdd => 'وضع علامة على هذه الآية';

  @override
  String get quranBookmarkRemove => 'إزالة العلامة';

  @override
  String get quranRiwaya => 'الرواية';

  @override
  String get quranRiwayaHafs => 'حفص عن عاصم';

  @override
  String get quranRiwayaWarsh => 'ورش عن نافع';

  @override
  String get quranRiwayaQalun => 'قالون عن نافع';

  @override
  String get quranRiwayaHafsWhere => 'الأكثر انتشارًا';

  @override
  String get quranRiwayaWarshWhere => 'المغرب العربي وغرب أفريقيا';

  @override
  String get quranRiwayaQalunWhere => 'ليبيا وتونس';

  @override
  String get quranRiwayaUnavailable =>
      'تعذّر فتح هذه الرواية، فبقي المصحف برواية حفص.';

  @override
  String get quranReadingOptions => 'خيارات القراءة';

  @override
  String get quranReadingMode => 'وضع القراءة';

  @override
  String get quranReadingModeMushaf => 'المصحف';

  @override
  String get quranReadingModeVerseByVerse => 'آية بآية';

  @override
  String get quranTranslation => 'الترجمة';

  @override
  String get quranChooseTranslation => 'اختر ترجمة';

  @override
  String get quranTranslationNone => 'بلا ترجمة';

  @override
  String get quranTranslationSearchHint => 'ابحث بالاسم أو المؤلف أو اللغة';

  @override
  String get quranTranslationNoMatch => 'لا توجد ترجمة مطابقة.';

  @override
  String quranTranslationCredit(Object name) {
    return 'الترجمة: $name';
  }

  @override
  String get quranTafsir => 'التفسير';

  @override
  String get quranChooseTafsir => 'اختر تفسيرًا';

  @override
  String get quranTafsirNone => 'بلا تفسير';

  @override
  String get quranTafsirSearchHint => 'ابحث بالاسم أو المؤلف أو اللغة';

  @override
  String get quranTafsirNoMatch => 'لا يوجد تفسير مطابق.';

  @override
  String quranTafsirCredit(Object name) {
    return 'التفسير: $name';
  }

  @override
  String get quranTafsirRead => 'قراءة التفسير';

  @override
  String get quranTafsirDisclaimer =>
      'هذا اجتهاد أحد العلماء في التفسير، وليس نص القرآن نفسه.';

  @override
  String get quranRecitation => 'التلاوة الصوتية';

  @override
  String get quranChooseReciter => 'اختر قارئًا';

  @override
  String get quranReciterNone => 'بدون قارئ';

  @override
  String get quranReciters => 'القراء';

  @override
  String get quranWordOther => 'الكلمة مختلفة';

  @override
  String get quranSoundOther => 'النطق مختلف';

  @override
  String get quranWordTip => 'اضغط على أي كلمة ملوّنة لتسمع الفرق عن حفص.';

  @override
  String get quranWordTipDone => 'فهمت';

  @override
  String get quranWordListen => 'استمع للفرق';

  @override
  String get quranWordColours => 'تلوين الفروق عن حفص';

  @override
  String get quranWordColoursNote =>
      'لا يشمل التلوين كل الفروق، كمقادير المدود.';

  @override
  String quranRecitersOf(String riwaya) {
    return 'قراء $riwaya';
  }

  @override
  String get quranVerseDownload => 'تحميل الآية';

  @override
  String get quranVerseDownloading => 'جارٍ تحميل الآية';

  @override
  String get quranReciterNoRecording =>
      'لا يوجد تسجيل لهذا الموضع بصوت هذا القارئ. اختر قارئًا آخر.';

  @override
  String quranReciterMissing(String suras) {
    return 'غير متاح بصوت هذا القارئ: $suras';
  }

  @override
  String get quranDownloads => 'التحميلات';

  @override
  String get quranDownloadReciter => 'تحميل التلاوة';

  @override
  String get quranDownloadMushaf => 'تحميل المصحف كاملًا';

  @override
  String quranDownloadMushafBody(String reciter, String size) {
    return 'ستُحفظ تلاوة $reciter داخل التطبيق. الحجم التقريبي $size. أبقِ التطبيق مفتوحًا أثناء التحميل، وإن أغلقته يُكمل من حيث توقف.';
  }

  @override
  String quranDownloadMushafBodyPlain(String reciter) {
    return 'ستُحفظ تلاوة $reciter داخل التطبيق. أبقِ التطبيق مفتوحًا أثناء التحميل، وإن أغلقته يُكمل من حيث توقف.';
  }

  @override
  String get quranDownloadStart => 'تحميل';

  @override
  String get quranDownloadPause => 'إيقاف مؤقت';

  @override
  String get quranDownloadResume => 'متابعة';

  @override
  String get quranDownloadCancel => 'إلغاء التحميل';

  @override
  String get quranDownloadWhole => 'المصحف كامل على جهازك';

  @override
  String quranDownloadRunning(String done, String total) {
    return 'جارٍ التحميل: $done من $total آية';
  }

  @override
  String get quranDownloadPaused => 'التحميل متوقف مؤقتًا';

  @override
  String get quranDownloadWifi => 'بانتظار شبكة واي فاي';

  @override
  String get quranDownloadConnection =>
      'تعذّر الاتصال، وستُعاد المحاولة تلقائيًا';

  @override
  String get quranDownloadStorage =>
      'تعذّر الحفظ. تأكد من وجود مساحة كافية ثم تابع.';

  @override
  String quranDownloadSura(String sura) {
    return 'تحميل سورة $sura';
  }

  @override
  String quranDownloadSuraRemove(String sura) {
    return 'حذف تلاوة سورة $sura';
  }

  @override
  String quranDownloadSuraWaiting(String sura) {
    return 'سورة $sura قيد التحميل، اضغط للإلغاء';
  }

  @override
  String get quranDownloadSuras => 'السور';

  @override
  String get quranDownloadOnDevice => 'على الجهاز';

  @override
  String quranDownloadAbout(String size) {
    return 'نحو $size';
  }

  @override
  String get quranDownloadRemoveAll => 'حذف تلاوات القارئ';

  @override
  String get quranDownloadRemoveTitle => 'حذف التلاوة؟';

  @override
  String quranDownloadRemoveBody(String size) {
    return 'ستُحذف $size من هذا الجهاز، ويمكنك تحميلها مرة أخرى.';
  }

  @override
  String get quranDownloadRemove => 'حذف';

  @override
  String get quranDownloadsEmpty => 'لا توجد تلاوات محفوظة بعد';

  @override
  String get quranDownloadsTotal => 'المساحة المستخدمة';

  @override
  String get quranKeepListened => 'حفظ ما أستمع إليه';

  @override
  String get quranKeepListenedBody =>
      'كل آية تسمعها تبقى على جهازك، فلا يعاد تحميلها.';

  @override
  String get quranMobileData => 'التحميل عبر بيانات الهاتف';

  @override
  String get quranMobileDataBody =>
      'عند إيقافه يكون التحميل عبر الواي فاي فقط.';

  @override
  String get quranDownloadsCredit =>
      'التلاوات من Quran Foundation وMP3Quran.net، ولكل قارئ حقه في تلاوته.';

  @override
  String sizeGigabytes(String size) {
    return '$size جيجابايت';
  }

  @override
  String sizeMegabytes(String size) {
    return '$size ميجابايت';
  }

  @override
  String get quranRecitersAll => 'كل القراء';

  @override
  String get quranRecitersKnown => 'قراء مشهورون';

  @override
  String get quranReciterSearch => 'ابحث باسم القارئ';

  @override
  String get quranReciterSearchNone => 'لا يوجد قارئ بهذا الاسم.';

  @override
  String quranSuraCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سورة',
      few: '$count سور',
      two: 'سورتان',
      one: 'سورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String quranReciterOnly(String suras) {
    return 'المتاح بصوت هذا القارئ: $suras';
  }

  @override
  String get quranDownloadAvailable => 'تحميل كل السور المتاحة';

  @override
  String get quranReciterChoose => 'اختر هذا القارئ';

  @override
  String get quranReciterCurrent => 'القارئ الحالي';

  @override
  String get quranStyleMurattal => 'مرتّل';

  @override
  String get quranStyleMujawwad => 'مجوّد';

  @override
  String get quranStyleMuallim => 'معلّم';

  @override
  String get quranListen => 'استماع';

  @override
  String get quranAudioPlay => 'تشغيل';

  @override
  String get quranAudioPause => 'إيقاف مؤقت';

  @override
  String get quranAudioPrevious => 'الآية السابقة';

  @override
  String get quranAudioNext => 'الآية التالية';

  @override
  String get quranAudioStop => 'إيقاف';

  @override
  String get quranAudioOptions => 'خيارات التلاوة';

  @override
  String get quranAudioSpeed => 'السرعة';

  @override
  String get quranAudioRepeat => 'تكرار الآية';

  @override
  String get quranAudioRepeatOnce => 'مرة';

  @override
  String get quranAudioSleep => 'مؤقت النوم';

  @override
  String get quranAudioSleepOff => 'بدون';

  @override
  String quranAudioSleepMinutes(Object minutes) {
    return '$minutes د';
  }

  @override
  String quranAudioSleepAt(Object time) {
    return 'يتوقف الساعة $time';
  }

  @override
  String get quranAudioChangeReciter => 'تغيير القارئ';

  @override
  String get quranQiraat => 'اختلافات القراءات';

  @override
  String get quranQiraatNone => 'لا توجد اختلافات قراءات معتمدة في هذه الآية.';

  @override
  String get quranQiraatDisclaimer =>
      'هذه قراءات أصيلة متواترة للقرآن، وليست تفسيرات بديلة.';

  @override
  String get quranQiraatCredit =>
      'بيانات القراءات: مؤسسة القرآن (Quran Foundation).';

  @override
  String get quranQiraatCategoryMeaning => 'المعنى';

  @override
  String get quranQiraatCategoryWording => 'الرسم';

  @override
  String get quranQiraatCategoryPronunciation => 'اللفظ';

  @override
  String get quranSearchTabQuran => 'نص القرآن';

  @override
  String get quranTranslationSearchPrompt => 'اكتب كلمة للبحث في الترجمة.';

  @override
  String get quranTranslationSearchNeedsEdition =>
      'اختر ترجمة أولاً للبحث في نصها.';

  @override
  String get quranSearchLoadMore => 'تحميل المزيد';

  @override
  String get quranSearchLoadMoreFailed => 'تعذّر تحميل مزيد من النتائج.';

  @override
  String get quranSurasHeading => 'السور';

  @override
  String get quranCredit =>
      'نص القرآن: مشروع تنزيل (tanzil.net)، مستخدَم دون أي تغيير وفق ترخيصه.';

  @override
  String get aboutQuranHeading => 'نص القرآن الكريم';

  @override
  String get aboutQuranBody =>
      'نص القرآن من مشروع تنزيل: Tanzil Quran Text (Uthmani, Version 1.1), Copyright (C) 2007-2026 Tanzil Project. الترخيص: المشاع الإبداعي، نَسب المُصنَّف 3.0. يُستخدم النص كما نُشر تمامًا دون أي تغيير، مع إشعار حقوقه. التحديثات: tanzil.net.';

  @override
  String get shareAsText => 'مشاركة كنص';

  @override
  String get shareAsImage => 'مشاركة كصورة';

  @override
  String get shareCardShareOne => 'مشاركة الصورة';

  @override
  String shareCardShareMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مشاركة الصور الـ$count',
      few: 'مشاركة الصور الـ$count',
      two: 'مشاركة الصورتين',
    );
    return '$_temp0';
  }

  @override
  String get verseShare => 'مشاركة الآيات';

  @override
  String verseSura(Object sura) {
    return 'سورة $sura';
  }

  @override
  String cardPublished(Object app) {
    return 'تم النشر بواسطة تطبيق $app';
  }

  @override
  String get verseShareImage => 'صورة';

  @override
  String get verseSharePage => 'صفحة';

  @override
  String get verseShareText => 'نص';

  @override
  String get verseCardTitle => 'مشاركة الآيات';

  @override
  String verseReference(Object number, Object sura) {
    return 'سورة $sura · الآية $number';
  }

  @override
  String verseReferenceRange(Object from, Object sura, Object to) {
    return 'سورة $sura · الآيات $from–$to';
  }

  @override
  String cardInvitation(Object app) {
    return 'حمّل $app · أندرويد وآيفون';
  }

  @override
  String get verseFrom => 'من';

  @override
  String get verseTo => 'إلى';

  @override
  String get verseDesignMushaf => 'صفحة مصحف';

  @override
  String get verseDesignNight => 'ليل';

  @override
  String get verseDesignMihrab => 'محراب';

  @override
  String get verseDesignEmerald => 'زمرّد وذهب';

  @override
  String get verseDesignDawn => 'فجر';

  @override
  String get verseDesignIvory => 'عاج';

  @override
  String get verseDesignLight => 'نور';

  @override
  String get verseVideo => 'فيديو للآيات';

  @override
  String get verseVideoMake => 'اعمل الفيديو';

  @override
  String get verseVideoNature => 'طبيعة';

  @override
  String get verseVideoMotion => 'حركة';

  @override
  String get verseVideoScript => 'خط';

  @override
  String get verseVideoOccasions => 'مناسبات';

  @override
  String get verseVideoVerse => 'الآية';

  @override
  String get verseVideoStyleRamadan => 'رمضان';

  @override
  String get verseVideoStyleFriday => 'الجمعة';

  @override
  String get verseVideoStyleLastTen => 'العشر الأواخر';

  @override
  String get verseVideoStyleEidFitr => 'عيد الفطر';

  @override
  String get verseVideoRamadanIn => 'باقي على رمضان';

  @override
  String verseVideoRamadanDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يوم تقريبًا',
      many: 'يومًا تقريبًا',
      few: 'أيام تقريبًا',
      two: 'يوم تقريبًا',
      one: 'يوم تقريبًا',
    );
    return '$_temp0';
  }

  @override
  String get verseVideoRamadanTitle => 'شهر\nرمضان';

  @override
  String get verseVideoFridayOver => 'يوم الجمعة';

  @override
  String get verseVideoFridayTitle => 'صلّوا\nعلى النبي';

  @override
  String get verseVideoLastTenTitle => 'العشر\nالأواخر';

  @override
  String get verseVideoLastTenUnder => 'من رمضان';

  @override
  String get verseVideoEidFitrTitle => 'عيد\nالفطر';

  @override
  String get verseVideoMoodCinema => 'سينما';

  @override
  String get verseVideoMoodOldFilm => 'فيلم قديم';

  @override
  String get verseVideoMoodNatural => 'طبيعي';

  @override
  String get verseVideoMoodWarm => 'دافئ';

  @override
  String get verseVideoMoodMoonlight => 'ضوء القمر';

  @override
  String get verseVideoReciter => 'القارئ';

  @override
  String get verseVideoSilent => 'بدون صوت';

  @override
  String get verseVideoReciterChange => 'اختيار قارئ';

  @override
  String get verseVideoLook => 'الشكل';

  @override
  String get verseVideoFrame => 'المقاس';

  @override
  String get verseVideoFrameFull => 'ملء الشاشة';

  @override
  String get verseVideoFrameBand => 'شريط عريض';

  @override
  String get verseVideoInk => 'لون الخط';

  @override
  String get verseVideoInkWhite => 'أبيض';

  @override
  String get verseVideoInkGold => 'ذهبي';

  @override
  String get verseVideoFont => 'نوع الخط';

  @override
  String get verseVideoFontMushaf => 'خط المصحف';

  @override
  String get verseVideoFontAmiri => 'أميري';

  @override
  String get verseVideoSurprise => 'فاجئني';

  @override
  String get verseVideoPreparing => 'جارٍ تحضير التلاوة…';

  @override
  String verseVideoMaking(String percent) {
    return 'جارٍ عمل الفيديو… $percent٪';
  }

  @override
  String get verseVideoKeepOpen => 'اترك التطبيق مفتوحًا حتى ينتهي.';

  @override
  String get verseVideoCancel => 'إلغاء';

  @override
  String get verseVideoVoiceFailed =>
      'تعذّر تحميل التلاوة. تأكد من الاتصال، أو اختر «بدون صوت».';

  @override
  String get verseVideoReady => 'الفيديو جاهز';

  @override
  String get verseVideoSave => 'حفظ في الصور';

  @override
  String get verseVideoSaved => 'حُفظ الفيديو في الصور';

  @override
  String get verseVideoSaveFailed => 'تعذّر حفظ الفيديو في الصور';

  @override
  String get verseVideoShare => 'مشاركة';

  @override
  String get verseVideoFailed => 'تعذّر عمل الفيديو. حاول مرة أخرى.';

  @override
  String verseVideoDesignLabel(String name, String reference) {
    return 'شكل الفيديو: $name، $reference';
  }

  @override
  String get verseVideoStyleField => 'حقل قمح';

  @override
  String get verseVideoStyleMilkyWay => 'ليل وبحيرة';

  @override
  String get verseVideoStyleLoneTree => 'شجرة وضباب';

  @override
  String get verseVideoStyleValley => 'وادي أخضر';

  @override
  String get verseVideoStyleSunset => 'غروب';

  @override
  String get verseVideoStyleDunes => 'كثبان';

  @override
  String get verseVideoStyleWaves => 'أمواج';

  @override
  String get verseVideoStyleForest => 'غابة';

  @override
  String get verseVideoStylePeaks => 'قمم الثلج';

  @override
  String get verseVideoStyleMeadow => 'زهور المساء';

  @override
  String get verseVideoStyleWaterfall => 'شلال';

  @override
  String get verseVideoStylePalms => 'نخيل';

  @override
  String get verseVideoStyleStars => 'نجوم';

  @override
  String get verseVideoStyleSea => 'بحر';

  @override
  String get verseVideoStyleWindow => 'مشربية';

  @override
  String get verseVideoStyleRosette => 'زليج';

  @override
  String get verseVideoStyleDay => 'يوم كامل';

  @override
  String get verseVideoStyleAurora => 'شفق';

  @override
  String get verseVideoStyleLanterns => 'فوانيس';

  @override
  String get verseVideoStyleRain => 'مطر';

  @override
  String get verseVideoStyleMoon => 'قمر';

  @override
  String get verseVideoStyleSilk => 'حرير';

  @override
  String get verseVideoStyleGoldDust => 'غبار الذهب';

  @override
  String get verseVideoStyleRipples => 'تموّجات';

  @override
  String get verseVideoStyleJourney => 'رحلة الكلمة';

  @override
  String get verseVideoStyleManuscript => 'مخطوطة';

  @override
  String get verseVideoStyleGoldLeaf => 'ماء الذهب';

  @override
  String get verseVideoStyleOneWord => 'كلمة كلمة';

  @override
  String get verseVideoStyleCarved => 'نقش على الحجر';

  @override
  String get verseVideoStyleNightInk => 'حبر الليل';

  @override
  String get verseVideoStyleBlossom => 'زهر الربيع';

  @override
  String get verseVideoStyleAutumn => 'خريف';

  @override
  String get verseVideoStyleLavender => 'لافندر';

  @override
  String get verseVideoStyleSnowfield => 'أرض بيضاء';

  @override
  String get verseVideoStyleOasis => 'واحة';

  @override
  String get verseVideoStyleCloudSea => 'بحر السحاب';

  @override
  String get verseVideoStyleMoonSea => 'قمر على البحر';

  @override
  String get verseVideoStyleOlives => 'زيتون';

  @override
  String get verseVideoStyleDuskDome => 'قبة وغروب';

  @override
  String get verseVideoStyleCourtyard => 'صحن المسجد';

  @override
  String get verseVideoStyleSunbeams => 'نور من النافذة';

  @override
  String get verseVideoStyleWhiteMosque => 'مسجد أبيض';

  @override
  String get verseVideoStyleArches => 'أروقة';

  @override
  String get verseVideoStyleDoorway => 'باب على الفجر';

  @override
  String get verseVideoStyleLamps => 'قناديل';

  @override
  String get verseVideoStyleDesertMosque => 'مسجد الصحراء';

  @override
  String get verseVideoStyleClouds => 'سحاب';

  @override
  String get verseVideoStyleFireflies => 'يراعات مضيئة';

  @override
  String get verseVideoStyleSnow => 'ثلج';

  @override
  String get verseVideoStylePetals => 'بتلات';

  @override
  String get verseVideoStyleSkyLanterns => 'فوانيس طائرة';

  @override
  String get verseVideoStyleGalaxy => 'مجرّة';

  @override
  String get verseVideoStyleGlass => 'زجاج ملوّن';

  @override
  String get verseVideoStyleGradient => 'ألوان سائلة';

  @override
  String get verseVideoStyleMinimal => 'أبيض هادي';

  @override
  String get verseVideoStyleNeon => 'نيون';

  @override
  String get verseVideoStyleEmerald => 'غلاف أخضر';

  @override
  String get verseVideoStyleSand => 'كتابة على الرمل';

  @override
  String get verseVideoMosques => 'مساجد';

  @override
  String get verseVideoAll => 'كل الأشكال';

  @override
  String get shareCardFailed =>
      'تعذّر إنشاء الصورة أو مشاركتها. حاول مرة أخرى.';

  @override
  String get quranFilterHint => 'ابحث عن سورة بالاسم أو الرقم';

  @override
  String get quranFilterNone => 'لا توجد سورة مطابقة.';

  @override
  String get quranSearchPrompt => 'اكتب كلمة للبحث في الآيات.';

  @override
  String get appName => 'سكينة';

  @override
  String countdownIn(String time) {
    return 'بعد $time';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساعة',
      few: '$count ساعات',
      two: 'ساعتين',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتين',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String durationJoin(String hours, String minutes) {
    return '$hours و$minutes';
  }

  @override
  String get durationUnderAMinute => 'أقل من دقيقة';

  @override
  String get remindersMore => 'تذكيرات أخرى';

  @override
  String get statusOn => 'مفعّل';

  @override
  String get statusOff => 'متوقف';

  @override
  String get salawatTitle => 'تذكيرات الصلاة على النبي ﷺ';

  @override
  String get salawatSwitch => 'تشغيل التذكيرات';

  @override
  String get salawatIntro => 'تذكيرات منتظمة خلال اليوم بحسب ساعة هاتفك.';

  @override
  String get salawatPreview => 'نص التذكير';

  @override
  String get salawatInterval => 'كم مرة';

  @override
  String salawatEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count ساعة',
      few: 'كل $count ساعات',
      two: 'كل ساعتين',
      one: 'كل ساعة',
    );
    return '$_temp0';
  }

  @override
  String get salawatWindow => 'خلال الفترة';

  @override
  String get timeFrom => 'من';

  @override
  String get timeTo => 'إلى';

  @override
  String get salawatSound => 'الصوت';

  @override
  String get salawatLeadNone => 'بدون تذكير مسبق';

  @override
  String get windowInvalid => 'يجب أن تكون النهاية بعد البداية.';

  @override
  String get quietTitle => 'أوقات الهدوء';

  @override
  String get quietSwitch => 'تفعيل أوقات الهدوء';

  @override
  String get quietIntro =>
      'لا تُرسَل تذكيرات الصلاة على النبي ﷺ في أوقات الهدوء. أما تذكيرات مواقيت الصلاة فتصل دائمًا.';

  @override
  String get quietPrayersSilent =>
      'تصل تذكيرات مواقيت الصلاة بلا صوت في أوقات الهدوء';

  @override
  String quietHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count تذكيرًا في اليومين القادمين تقع في أوقات الهدوء ولن تُرسَل.',
      few: '$count تذكيرات في اليومين القادمين تقع في أوقات الهدوء ولن تُرسَل.',
      two: 'تذكيران في اليومين القادمين يقعان في أوقات الهدوء ولن يُرسَلا.',
      one: 'تذكير واحد في اليومين القادمين يقع في أوقات الهدوء ولن يُرسَل.',
      zero: 'لا يوجد تذكير محجوب في اليومين القادمين.',
    );
    return '$_temp0';
  }

  @override
  String get dailyHadithHeading => 'حديث اليوم';

  @override
  String dailyHadithFrom(String category) {
    return 'من تصنيف: $category';
  }

  @override
  String get dailyHadithUnavailable => 'تعذّر عرض حديث اليوم الآن.';

  @override
  String get dailyHadithRemember => 'الاختيار من التصنيفات التي أفتحها';

  @override
  String get dailyHadithRememberHint =>
      'وإلا فيُختار من التصنيفات الرئيسية كلها. تبقى هذه القائمة على هاتفك فقط.';

  @override
  String widgetPrayerIn(String prayer) {
    return '$prayer بعد';
  }

  @override
  String get widgetIftarIn => 'الإفطار بعد';

  @override
  String get widgetSuhoorEndsIn => 'ينتهي السحور بعد';

  @override
  String get widgetIftarNow => 'حان الإفطار';

  @override
  String get widgetRamadanIn => 'رمضان بعد';

  @override
  String widgetDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get widgetEid => 'عيد مبارك';

  @override
  String widgetRamadanDay(int day) {
    return '$day رمضان';
  }

  @override
  String get widgetThen => 'ثم';

  @override
  String get remindersSoundAdhan => 'الأذان';

  @override
  String get remindersFullAdhan => 'تشغيل الأذان كاملًا في التطبيق';

  @override
  String get remindersFullAdhanHint =>
      'صوت الإشعار نفسه مقطع قصير (الحد الأقصى لنظام آيفون نصف دقيقة). مع هذا الخيار، يُشغَّل الأذان كاملًا داخل التطبيق إذا كان مفتوحًا وقت التذكير، أو عند الضغط على الإشعار.';

  @override
  String get adhanTitle => 'صوت الأذان';

  @override
  String get adhanIntro =>
      'اختر تسجيلًا للأذان لتذكير وقت كل صلاة. لا يُنزَّل إلا حين تطلب ذلك، ويبقى على هاتفك.';

  @override
  String get adhanPrayerOnly =>
      'يُسمَع في تذكير وقت الصلاة فقط، لا في التذكير المبكر ولا الشروق ولا تذكير الصلاة على النبي.';

  @override
  String adhanSize(String mb) {
    return '$mb ميغابايت';
  }

  @override
  String adhanDownload(String size) {
    return 'تنزيل ($size)';
  }

  @override
  String get adhanDownloading => 'جارٍ التنزيل…';

  @override
  String get adhanUse => 'استخدم هذا الأذان';

  @override
  String get adhanInUse => 'قيد الاستخدام';

  @override
  String get adhanDelete => 'حذف الملف';

  @override
  String get adhanFailedNetwork =>
      'تعذّر التنزيل. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get adhanFailedFile => 'لم يكن الملف تسجيلًا صالحًا فلم يُحفَظ.';

  @override
  String get adhanUnsupported =>
      'تعذّر على هذا الهاتف استخدام التسجيل صوتًا للإشعار.';

  @override
  String get adhanNoReminderSound =>
      'يمكن لهذا الهاتف تنزيل تسجيل وتشغيله هنا، لكن لا يمكن استخدامه صوتًا لتذكير الصلاة.';

  @override
  String get adhanBrowseTile => 'تسجيلات الأذان';

  @override
  String get adhanPlay => 'تشغيل';

  @override
  String get adhanStop => 'إيقاف';

  @override
  String get adhanVolume => 'مستوى الصوت';

  @override
  String adhanSourceLine(String source) {
    return 'التسجيلات من $source. وحقوقها لأصحابها.';
  }

  @override
  String adhanTestHint(String test) {
    return 'لتسمعه، ارجع واضغط «$test».';
  }

  @override
  String get adhanChooseTile => 'اختر أذانًا';

  @override
  String get adhanNoneChosen => 'لم يُختر';

  @override
  String get wakeUpHeading => 'المنبّه قبل الفجر';

  @override
  String get wakeUpSwitch => 'أيقظني قبل الفجر';

  @override
  String get wakeUpHint =>
      'يُسمَع تسجيلٌ في الوقت الذي تختاره لتكون مستيقظًا قبل الأذان. ويعمل حتى لو كانت التذكيرات صامتة.';

  @override
  String wakeUpBefore(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'قبل الفجر بـ $minutes دقيقة',
      many: 'قبل الفجر بـ $minutes دقيقة',
      few: 'قبل الفجر بـ $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String wakeUpExactHint(String setting) {
    return 'لمنبّه في وقته بالضبط، فعّل «$setting» أعلاه.';
  }

  @override
  String get wakeUpChannel => 'المنبّه قبل الفجر';

  @override
  String get remindersNearHint =>
      'يقول التذكير المبكر إن الصلاة اقتربت، بتسجيل قصير.';

  @override
  String get settingsLanguageHeading => 'اللغة والأرقام';

  @override
  String get settingsMushafHeading => 'المصحف';

  @override
  String get settingsStorageHeading => 'الحفظ على الهاتف';

  @override
  String onboardingWelcome(String appName) {
    return 'أهلًا بك في $appName';
  }

  @override
  String get onboardingWelcomeLine =>
      'مواقيت صلاتك وأذكارك وحديث كل يوم، في مكان واحد.';

  @override
  String onboardingStep(String step, String total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get onboardingPlaceTitle => 'أين تصلّي؟';

  @override
  String get onboardingPlaceBody =>
      'نحتاج موقعك لنحسب مواقيت الصلاة واتجاه القبلة بدقة حيث أنت. يُقرأ عند فتح التطبيق ليبقى صحيحًا إذا سافرت، ويبقى على هاتفك، ولا يُرسَل إلى أي مكان. وإن شئت فاختر مدينتك بنفسك.';

  @override
  String get onboardingRemindersTitle => 'لا تفُتك صلاة';

  @override
  String onboardingRemindersBody(String place) {
    return 'سنذكّرك بكل صلاة عند دخول وقتها في $place. لذلك نطلب إذنك بإرسال الإشعارات، ولن يصلك إلا ما تختاره هنا.';
  }

  @override
  String get onboardingRemindersBodyHere =>
      'سنذكّرك بكل صلاة عند دخول وقتها حيث أنت. لذلك نطلب إذنك بإرسال الإشعارات، ولن يصلك إلا ما تختاره هنا.';

  @override
  String get onboardingTodayTimes => 'مواقيت اليوم';

  @override
  String get onboardingAdhan => 'الأذان عند دخول الوقت';

  @override
  String onboardingAdhanHint(String name) {
    return 'أذان قصير بصوت $name. تغيّره متى شئت من التذكيرات.';
  }

  @override
  String get onboardingSalawat => 'الصلاة على النبي ﷺ';

  @override
  String get onboardingSalawatHint => 'تذكير لطيف كل ساعتين خلال النهار.';

  @override
  String get onboardingExactHint =>
      'ليصل كل تذكير في دقيقته. سيفتح أندرويد صفحة «المنبهات والتذكيرات» لتسمح به.';

  @override
  String get onboardingTurnOn => 'شغّل التذكيرات';

  @override
  String onboardingRefused(String prayerTab, String reminders) {
    return 'لم يُسمح بالإشعارات، فلن تصلك التذكيرات. يمكنك تشغيلها لاحقًا من «$prayerTab» ثم «$reminders».';
  }

  @override
  String get ramadanPrepTitle => 'تجهيزات رمضان';

  @override
  String get imsakiyaTitle => 'الإمساكية';

  @override
  String get qadaTitle => 'قضاء الصيام';

  @override
  String get ramadanBagTitle => 'شنطة رمضان';

  @override
  String get qadaEmptyTitle => 'لم تحدّد بعد';

  @override
  String get qadaEmptyBody =>
      'إن كان عليك أيام من رمضان فاتتك، سجّلها هنا وسنعدّها معك يومًا بيوم.';

  @override
  String get qadaHowMany => 'كم يومًا عليك؟';

  @override
  String get qadaOther => 'عدد آخر';

  @override
  String get qadaNotSure => 'لست متأكدًا؟ اختر تقريبًا، ويمكنك تعديله لاحقًا.';

  @override
  String qadaSaveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يومًا واحدًا',
    );
    return 'احفظ $_temp0';
  }

  @override
  String get qadaNothingOwed => 'لا شيء عليّ · أخفِ هذا';

  @override
  String get qadaOwedLabel => 'ما زال عليك';

  @override
  String qadaDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String qadaProgress(int done, int total) {
    return 'تم $done من $total';
  }

  @override
  String get qadaMarkToday => 'صمتُ اليوم يوم قضاء';

  @override
  String get qadaMarkedToday => 'سُجّل اليوم';

  @override
  String get qadaUndo => 'سجّلتَ بالخطأ؟ أزِل يومًا';

  @override
  String qadaAdvice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له $days يوم.',
      many:
          'على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له $days يومًا.',
      few: 'على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له $days أيام.',
      two: 'على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له يومان.',
      one: 'على مهلك. الأفضل أن تُتمّها قبل رمضان القادم، وبقي له يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String get qadaTotalTitle => 'الأيام التي كانت عليك';

  @override
  String get qadaTotalHint => 'إن تذكّرت عددًا آخر، عدّله هنا.';

  @override
  String get qadaIncrease => 'زيادة يوم';

  @override
  String get qadaDecrease => 'إنقاص يوم';

  @override
  String get qadaRecentTitle => 'آخر الأيام المسجّلة';

  @override
  String get qadaFinished => 'أتممتَ أيام القضاء';

  @override
  String get qadaOtherTitle => 'عدد الأيام';

  @override
  String get qadaSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get qadaUnavailable => 'عدّاد القضاء غير متاح الآن.';

  @override
  String get greetingTitle => 'كروت التهنئة';

  @override
  String get greetingHubHint => 'كارت باسمك لأهلك وأصحابك.';

  @override
  String get greetingEntryRamadan => 'هنّئ أحبابك برمضان';

  @override
  String get greetingEntryEid => 'هنّئ أحبابك بالعيد';

  @override
  String get greetingEntryHint => 'اختر كارتًا واكتب اسمك وشاركه.';

  @override
  String get greetingRamadanKareem => 'رمضان كريم';

  @override
  String get greetingRamadanMubarak => 'رمضان مبارك';

  @override
  String get greetingEveryYear => 'كل عام وأنتم بخير';

  @override
  String get greetingEidMubarak => 'عيد مبارك';

  @override
  String get greetingEidSaid => 'عيد سعيد';

  @override
  String get greetingLineRamadan => 'كل عام وأنتم بخير';

  @override
  String get greetingLineEid => 'كل عام وأنتم بخير';

  @override
  String greetingTo(String name) {
    return 'إلى $name';
  }

  @override
  String greetingFrom(String name) {
    return 'من $name';
  }

  @override
  String get greetingToHint => 'إلى (اختياري)';

  @override
  String get greetingFromHint => 'اسمك';

  @override
  String get greetingStory => 'ستوري';

  @override
  String get greetingPost => 'منشور';

  @override
  String get greetingShare => 'مشاركة';

  @override
  String greetingDesignLabel(String design, String words) {
    return 'شكل الكارت: $design، $words';
  }

  @override
  String get greetingDesignLanterns => 'فوانيس';

  @override
  String get greetingDesignArches => 'أقواس الفجر';

  @override
  String get greetingDesignTent => 'خيامية';

  @override
  String get greetingDesignCrescent => 'هلال ذهبي';

  @override
  String get greetingDesignGlass => 'زجاج معشّق';

  @override
  String get greetingDesignSunset => 'غروب المدينة';

  @override
  String get greetingDesignIvory => 'خطوط ذهبية';

  @override
  String get greetingDesignLight => 'دائرة نور';

  @override
  String get ramadanLightsTitle => 'زينة رمضان';

  @override
  String get ramadanLightsHint =>
      'فوانيس وأنوار في الشاشة الرئيسية من قبل رمضان إلى أيام العيد.';

  @override
  String get ramadanStartTitle => 'متى أول أيام رمضان عندك؟';

  @override
  String get ramadanStartHint => 'قد يختلف اليوم من بلد إلى بلد.';

  @override
  String get ramadanStartConfirm => 'تأكيد';

  @override
  String ramadanStartSaved(String day) {
    return 'رمضان يبدأ $day. يمكنك تغييره من إعدادات التاريخ الهجري.';
  }

  @override
  String get ramadanRemindersTitle => 'تذكيرات رمضان';

  @override
  String get ramadanIftarSwitch => 'قبل الإفطار';

  @override
  String ramadanIftarHint(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'قبل المغرب بـ $minutes دقيقة',
      many: 'قبل المغرب بـ $minutes دقيقة',
      few: 'قبل المغرب بـ $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String get ramadanSuhoorSwitch => 'قبل نهاية السحور';

  @override
  String get ramadanSuhoorHint => 'في الوقت الذي تختاره قبل الفجر';

  @override
  String get ramadanRemindersFooter =>
      'تأتي في أيام رمضان فقط، حسب مواقيت مكانك.';

  @override
  String ramadanExactHint(String setting) {
    return 'قد يتأخر التذكير قليلًا. ليصلك في دقيقته، فعّل «$setting» في صفحة التذكيرات.';
  }

  @override
  String get qadaReminderTitle => 'تذكير هادئ';

  @override
  String get qadaReminderBody => 'افتح التطبيق لتحديث عدّادك.';

  @override
  String get qadaReminderSwitch => 'ذكّرني (اختياري)';

  @override
  String get qadaReminderHint =>
      'تذكير هادئ مرة في الأسبوع، يوم الجمعة الساعة 5 مساءً. لا يذكر سبب العدّاد.';

  @override
  String get qadaReminderProblem =>
      'تعذّر تشغيل التذكير. تأكد أن الإشعارات مسموح بها للتطبيق.';

  @override
  String qadaDayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: '$count يومين',
      one: '$count يوم',
    );
    return '$_temp0';
  }

  @override
  String imsakiyaHeading(String year) {
    return 'رمضان $year هـ';
  }

  @override
  String get imsakiyaApprox => 'مواعيد تقريبية';

  @override
  String get imsakiyaColDay => 'رمضان';

  @override
  String get imsakiyaColDate => 'التاريخ';

  @override
  String get imsakiyaColFajr => 'الفجر';

  @override
  String get imsakiyaColFajrSub => 'آخر سحور';

  @override
  String get imsakiyaColMaghrib => 'المغرب';

  @override
  String get imsakiyaColMaghribSub => 'الإفطار';

  @override
  String get imsakiyaShare => 'مشاركة كصورة';

  @override
  String get imsakiyaFooter => 'المواعيد تقريبية، راجع مواعيد مدينتك';

  @override
  String get imsakiyaNeedsPlace =>
      'حدّد مدينتك أولًا من قسم مواقيت الصلاة، وبعدها يُحسب الجدول على جهازك.';

  @override
  String get imsakiyaUnavailable =>
      'تعذّر حساب الجدول لهذا المكان أو هذه السنة.';

  @override
  String get imsakiyaShareFailed => 'تعذّرت مشاركة الصورة. حاول مرة أخرى.';

  @override
  String get imsakiyaCurrentLocation => 'الموقع الحالي';

  @override
  String get bagPickerTitle => 'ماذا ستضع في شنطتك؟';

  @override
  String get bagPickerBody =>
      'اختر من عادة إلى ثلاث عادات. كلما فعلتها امتلأت الشنطة.';

  @override
  String get bagHabitWird => 'ورد يومي من القرآن';

  @override
  String get bagHabitWirdHint => 'علّم عندما تنتهي من وردك';

  @override
  String get bagHabitPrayers => 'الصلوات الخمس';

  @override
  String get bagHabitPrayersHint => 'تُسجَّل من صفحة الصلاة';

  @override
  String get bagHabitAdhkar => 'أذكار الصباح والمساء';

  @override
  String get bagHabitAdhkarHint => 'علّم عندما تنتهي منها';

  @override
  String bagStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هيا نبدأ · $count عادة',
      many: 'هيا نبدأ · $count عادة',
      few: 'هيا نبدأ · $count عادات',
      two: 'هيا نبدأ · عادتان',
      one: 'هيا نبدأ · عادة واحدة',
    );
    return '$_temp0';
  }

  @override
  String bagSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حفظ · $count عادة',
      many: 'حفظ · $count عادة',
      few: 'حفظ · $count عادات',
      two: 'حفظ · عادتان',
      one: 'حفظ · عادة واحدة',
    );
    return '$_temp0';
  }

  @override
  String bagFilled(int percent) {
    return 'امتلأت الشنطة $percent٪';
  }

  @override
  String bagDaysToRamadan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'باقٍ $count يوم على رمضان',
      many: 'باقٍ $count يومًا على رمضان',
      few: 'باقٍ $count أيام على رمضان',
      two: 'باقٍ يومان على رمضان',
      one: 'باقٍ يوم واحد على رمضان',
    );
    return '$_temp0';
  }

  @override
  String get bagStreakLabel => 'متتالية';

  @override
  String get bagToday => 'اليوم';

  @override
  String get bagOneTapEach => 'لمسة واحدة لكل عادة';

  @override
  String get bagDone => 'تم';

  @override
  String get bagTapWhenDone => 'المس عند الانتهاء';

  @override
  String bagPrayersSoFar(int count) {
    return '$count من 5 حتى الآن';
  }

  @override
  String get bagPrayersAll => 'سُجّلت الصلوات الخمس';

  @override
  String get bagGentle => 'فاتك يوم؟ لا بأس. ما في الشنطة لا يضيع.';

  @override
  String get bagEdit => 'تغيير العادات';

  @override
  String get bagSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get bagUnavailable => 'تعذّر فتح الشنطة الآن.';

  @override
  String get hubSubtitle => 'كل ما هنا اختياري، خذ ما يناسبك.';

  @override
  String hubDaysIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رمضان بعد $count يوم',
      many: 'رمضان بعد $count يومًا',
      few: 'رمضان بعد $count أيام',
      two: 'رمضان بعد يومين',
      one: 'رمضان بعد يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get hubChipActive => 'نشطة';

  @override
  String get hubChipStart => 'ابدأ';

  @override
  String get hubChipReady => 'جاهزة';

  @override
  String get hubChipDone => 'أُنجز';

  @override
  String get hubBagIdle => 'اختر عادات صغيرة';

  @override
  String get hubQadaIdle => 'سجّل أيام القضاء';

  @override
  String get homeBadge => 'جديد · تجهيزات رمضان';

  @override
  String get homeTagline => 'ثلاث عادات صغيرة من الآن، تصل رمضان وأنت مستعد.';

  @override
  String get homeCta => 'جهّز شنطتك';

  @override
  String get khatmaTitle => 'الختمة';

  @override
  String get khatmaStart => 'ابدأ ختمة';

  @override
  String get khatmaStartHint => 'حدّد المدة، ونقسّم لك الورد على الأيام';

  @override
  String get khatmaNew => 'ختمة جديدة';

  @override
  String get khatmaList => 'الختمات';

  @override
  String get khatmaName => 'الاسم';

  @override
  String get khatmaNameHint => 'اكتب اسمًا للختمة';

  @override
  String get khatmaNameRamadan => 'ختمة رمضان';

  @override
  String get khatmaNameMine => 'ختمتي';

  @override
  String get khatmaNameFamily => 'ختمة العائلة';

  @override
  String get khatmaDailyWird => 'وردك كل يوم';

  @override
  String khatmaPageUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صفحة',
      few: 'صفحات',
    );
    return '$_temp0';
  }

  @override
  String khatmaPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String khatmaAboutJuz(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count أجزاء',
      two: 'نحو جزأين',
      one: 'نحو جزء',
    );
    return '$_temp0';
  }

  @override
  String get khatmaPlanRamadan => 'رمضان';

  @override
  String get khatmaPlanTwice => 'مرتان في رمضان';

  @override
  String get khatmaPlanOther => 'مدة أخرى';

  @override
  String get khatmaWhen => 'الموعد';

  @override
  String get khatmaStarts => 'تبدأ';

  @override
  String get khatmaEnds => 'تنتهي';

  @override
  String khatmaDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String khatmaInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم',
      many: 'بعد $count يومًا',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
      zero: 'آخر يوم',
    );
    return '$_temp0';
  }

  @override
  String get khatmaFrom => 'البداية';

  @override
  String get khatmaFromStart => 'من الفاتحة';

  @override
  String get khatmaFromLast => 'من آخر قراءة';

  @override
  String khatmaPageAt(int page) {
    return 'ص $page';
  }

  @override
  String get khatmaByPrayer => 'قسّم الورد على الصلوات';

  @override
  String khatmaAfterPrayer(String pages) {
    return '$pages بعد كل صلاة';
  }

  @override
  String get khatmaToday => 'ورد اليوم';

  @override
  String khatmaReadOf(int read, int total) {
    return '$read من $total';
  }

  @override
  String khatmaJuzOf(int count) {
    return '$count من 30 جزءًا';
  }

  @override
  String khatmaContinue(int page) {
    return 'تابع القراءة · ص $page';
  }

  @override
  String get khatmaContinueShort => 'تابع القراءة';

  @override
  String khatmaStartsWhen(String when) {
    return 'تبدأ $when';
  }

  @override
  String get khatmaWirdDone => 'أتممت ورد اليوم';

  @override
  String get khatmaOthers => 'ختمات أخرى';

  @override
  String get khatmaOngoing => 'جارية';

  @override
  String get khatmaCompleted => 'مكتملة';

  @override
  String get khatmaActive => 'النشطة';

  @override
  String get khatmaListFooter =>
      'النشطة هي التي تظهر في الرئيسية. يمكنك متابعة 5 ختمات في وقت واحد.';

  @override
  String get khatmaNoneCompleted => 'لم تكتمل ختمة بعد';

  @override
  String get khatmaMakeActive => 'اجعلها النشطة';

  @override
  String get khatmaOptions => 'خيارات الختمة';

  @override
  String get khatmaRename => 'غيّر الاسم';

  @override
  String get khatmaChangeEnd => 'غيّر الموعد';

  @override
  String get khatmaReached => 'وصلت إلى صفحة…';

  @override
  String get khatmaReachedHint => 'كل الصفحات حتى هذه الصفحة تُحسب مقروءة';

  @override
  String get khatmaPageRange => 'اكتب رقمًا من 1 إلى 604';

  @override
  String get khatmaDelete => 'احذف الختمة';

  @override
  String khatmaDeleteTitle(String name) {
    return 'حذف «$name»؟';
  }

  @override
  String get khatmaDeleteBody => 'يُحذف تقدّمك فيها، ولا يمكن التراجع عنه.';

  @override
  String get khatmaSave => 'احفظ';

  @override
  String khatmaMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاتك $count يوم',
      many: 'فاتك $count يومًا',
      few: 'فاتك $count أيام',
      two: 'فاتك يومان',
      one: 'فاتك يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get khatmaOverdue => 'انتهى الموعد وما زالت هناك صفحات';

  @override
  String get khatmaAdjustTitle => 'هل نضبط الورد؟';

  @override
  String get khatmaAdjustBody => 'لا بأس، اختر ما يناسبك.';

  @override
  String get khatmaSpread => 'وزّع الباقي على الأيام';

  @override
  String khatmaSpreadHint(String pages) {
    return '$pages في اليوم · الموعد نفسه';
  }

  @override
  String khatmaExtend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مدّ الموعد $count يوم',
      many: 'مدّ الموعد $count يومًا',
      few: 'مدّ الموعد $count أيام',
      two: 'مدّ الموعد يومين',
      one: 'مدّ الموعد يومًا',
    );
    return '$_temp0';
  }

  @override
  String khatmaExtendHint(String pages) {
    return '$pages في اليوم';
  }

  @override
  String get khatmaDone => 'تمّت الختمة';

  @override
  String khatmaTook(String days) {
    return 'في $days';
  }

  @override
  String get khatmaBackHome => 'ارجع إلى الرئيسية';

  @override
  String get khatmaLimit =>
      'يمكنك متابعة 5 ختمات في وقت واحد. أكمل واحدة أو احذفها أولًا.';

  @override
  String get khatmaSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get khatmaUnavailable => 'تعذّر فتح ختماتك الآن.';

  @override
  String get khatmaWeekLetters => 'س,ح,ن,ث,ر,خ,ج';

  @override
  String khatmaLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقيت $count صفحة',
      few: 'بقيت $count صفحات',
      two: 'بقيت صفحتان',
      one: 'بقيت صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String khatmaYourPlace(int page) {
    return 'وردك عند ص $page';
  }

  @override
  String get khatmaReachedHere => 'وصلت إلى هنا في ختمتي';

  @override
  String khatmaGoToPlace(int page) {
    return 'اذهب إلى ص $page';
  }

  @override
  String get khatmaFocus => 'قراءة بلا أزرار';

  @override
  String get khatmaShowBar => 'أظهر الأزرار';

  @override
  String get khatmaOk => 'تم';

  @override
  String get khatmaAnas =>
      'عن ثابت قال: كَانَ أَنَسٌ إِذَا خَتَمَ الْقُرْآنَ جَمَعَ وَلَدَهُ وَأَهْلَ بَيْتِهِ فَدَعَا لَهُمْ';

  @override
  String get khatmaAnasSource =>
      'رواه الدارمي (3517) موقوفًا على أنس بن مالك رضي الله عنه، وصححه ابن حجر.';

  @override
  String khatmaJumpTitle(int page) {
    return 'وصلت إلى ص $page؟';
  }

  @override
  String khatmaJumpBody(String pages) {
    return 'تُضاف $pages إلى ما قرأته اليوم.';
  }

  @override
  String get khatmaJumpEnds => 'وبها تكتمل الختمة، ولا يمكن التراجع عن ذلك.';

  @override
  String get khatmaJumpYes => 'نعم، أضفها';

  @override
  String get khatmaGo => 'تابع';
}
