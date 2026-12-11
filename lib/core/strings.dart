import 'package:flutter/widgets.dart';

/// Arabic-only UI for now. The table is keyed so more languages can be added
/// later without touching the screens.
class S {
  const S();
  static const S instance = S();

  String t(String key) => _ar[key] ?? key;

  static const Map<String, String> _ar = {
    'app.name': 'رشاد',
    'app.tagline': 'طريقك للعلم والذكر والعمل الصالح',
    'nav.home': 'الرئيسية',
    'nav.quran': 'القرآن',
    'nav.library': 'المكتبة',
    'nav.worship': 'العبادات',
    'nav.settings': 'الإعدادات',
    'home.greeting': 'السلام عليكم',
    'home.dailyAyah': 'آية اليوم',
    'home.dailyHadith': 'حديث اليوم',
    'home.continue': 'أكمل قراءتك',
    'home.quick': 'وصول سريع',
    'home.favorites': 'المفضلة',
    'home.ramadan': 'شهر رمضان المبارك',
    'home.ramadanSoon': 'قريبًا بإذن الله',
    'home.ramadanDays': 'يومًا باقية',
    'home.noFav': 'لم تضف سورًا للمفضلة بعد',
    'home.lastAyah': 'آية',
    'quran.title': 'القرآن الكريم',
    'quran.surahs': 'السور',
    'quran.juz': 'الأجزاء',
    'quran.favorites': 'المفضلة',
    'quran.search': 'ابحث في القرآن',
    'quran.searchHint': 'اكتب كلمة أو جزءًا من آية',
    'quran.noResults': 'لا نتائج',
    'quran.ayahs': 'آية',
    'quran.meccan': 'مكية',
    'quran.medinan': 'مدنية',
    'quran.bismillah': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'quran.fontSize': 'حجم الخط',
    'quran.bookmark': 'حفظ موضع القراءة',
    'quran.bookmarked': 'تم حفظ الموضع',
    'quran.favAdd': 'أضف للمفضلة',
    'quran.favRemove': 'إزالة من المفضلة',
    'quran.play': 'استماع',
    'quran.pause': 'إيقاف مؤقت',
    'quran.reciter': 'القارئ',
    'quran.chooseReciter': 'اختر القارئ',
    'quran.notAvailable': 'غير متاحة لهذا القارئ',
    'quran.offlineNote': 'النص القرآني كامل داخل التطبيق ويعمل بدون إنترنت. الصوت يحتاج اتصالًا.',
    'quran.juzN': 'الجزء',
    'quran.goTo': 'انتقال',
    'lib.title': 'المكتبة',
    'lib.subtitle': 'الحديث والتفسير والسيرة والدروس',
    'worship.title': 'العبادات',
    'worship.tasbih': 'المسبحة',
    'worship.tasbihReset': 'تصفير',
    'worship.target': 'الهدف',
    'settings.title': 'الإعدادات',
    'settings.theme': 'المظهر',
    'settings.light': 'فاتح',
    'settings.dark': 'داكن',
    'settings.system': 'حسب النظام',
    'settings.quranSize': 'حجم خط القرآن',
    'settings.reciter': 'القارئ الافتراضي',
    'settings.about': 'عن التطبيق',
    'settings.version': 'النسخة',
    'settings.stage': 'المرحلة',
    'soon': 'المرحلة القادمة',
    'soonBody': 'هذا القسم جاهز في الخطة وهينزل في مرحلة قادمة من التطبيق.',
    'close': 'إغلاق',
    'ok': 'تمام',
  };
}

extension StringsX on BuildContext {
  S get s => S.instance;
  String tr(String key) => S.instance.t(key);
}
