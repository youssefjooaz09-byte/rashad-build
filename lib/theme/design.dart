import 'package:flutter/material.dart';

import 'maab_theme.dart';

/// نظام التصميم الموحّد لتطبيق رشاد (النسخة الأولى — معاينة الرئيسية).
///
/// كل شاشة جديدة تقرأ من هنا: الألوان، مقاسات المسافات، الاستدارة، الظلال،
/// أحجام الأيقونات، وسلّم الخطوط. الملف المرجعي المكتوب هو docs/DESIGN_SYSTEM.md.
///
/// الهوية: أخضر زيتوني غامق + ذهبي هادي
/// (Soft Gold) + كريمي للنص. مساحة واسعة، حدود رفيعة، وذهب للتمييز فقط.
class D {
  D._();

  /// الوضع الحالي: false = فاتح، true = غامق.
  static bool dark = false;

  // ------------------------------------------------------------------ ألوان
  // القيم الابتدائية من اللوحة نفسها (MaabPalette.light) — مفيش نسخة تانية
  // من الألوان هنا. [apply] بتبدّلها بلوحة الوضع المطلوب قبل بناء الثيم.
  /// خلفية الشاشة.
  static Color bg = MaabPalette.light.bg;

  /// سطح الكارت الأساسي.
  static Color surface = MaabPalette.light.surface;

  /// سطح أعلى درجة (داخل الكارت أو فوقه).
  static Color surfaceAlt = MaabPalette.light.surfaceAlt;

  /// حدود رفيعة بين الأسطح.
  static Color border = MaabPalette.light.border;

  /// الذهبي: للأيقونات والتمييز والحدود المهمة.
  static Color gold = MaabPalette.light.gold;

  /// ذهبي النص: في الفاتح أغمق (٦.٩١:١ على الخلفية) وفي الغامق نفس الذهبي.
  /// استخدمه مع أي نص ذهبي، وخلّي [gold] للأيقونات والحدود والتعبئة.
  static Color goldText = MaabPalette.light.goldInk;

  /// نفس [goldText] باسم واضح للاستخدام مع النصوص.
  static Color get goldInk => goldText;

  /// النص الأساسي.
  static Color text = MaabPalette.light.text;

  /// النص الثانوي — من اللوحة زي باقي الألوان، عشان شاشة بتقرأ D وشاشة
  /// بتقرأ p ما يطلعوش بدرجتين مختلفتين.
  static Color muted = MaabPalette.light.muted;

  /// أخضر رشاد للنجاح/التقدّم (يظهر في الوضعين).
  static Color success = MaabPalette.light.ok;

  /// خطأ/تحذير.
  static Color danger = MaabPalette.light.bad;


  /// يضبط كل التوكنز على الوضع المطلوب. بيتنادى من AppTheme قبل بناء الثيم.
  static void apply(bool isDark) {
    // مصدر واحد: القيم بتيجي من MaabPalette مش من نسخة تانية هنا، عشان ما
    // يحصلش إن الاتنين يفترقوا (حصل قبل كده في surfaceAlt الغامق).
    final p = isDark ? MaabPalette.dark : MaabPalette.light;
    dark = isDark;
    bg = p.bg;
    surface = p.surface;
    surfaceAlt = p.surfaceAlt;
    border = p.border;
    gold = p.gold;
    goldText = p.goldInk;
    text = p.text;
    muted = p.muted;
    success = p.ok;
    danger = p.bad;
  }

  // ---------------------------------------------------------------- مسافات
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;

  /// هامش الشاشة الجانبي الموحّد.
  static const double gutter = 20;

  /// المسافة بين الأقسام الكبيرة.
  static const double sectionGap = 20;

  // --------------------------------------------------------------- استدارة
  static const double rSm = 12;
  static const double rMd = 18;
  static const double rLg = 26;

  static const BorderRadius radSm = BorderRadius.all(Radius.circular(rSm));
  static const BorderRadius radMd = BorderRadius.all(Radius.circular(rMd));
  static const BorderRadius radLg = BorderRadius.all(Radius.circular(rLg));

  // ------------------------------------------------------------------ ظلال
  /// ظل الكارت العادي: خفيف جدًا في الفاتح، أعمق في الغامق.
  static List<BoxShadow> get shadowSm => [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.16)
              : Colors.black.withValues(alpha: 0.05),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  /// ظل الكارت المميّز (بطاقة الصلاة القادمة).
  static List<BoxShadow> get shadowLg => [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.20)
              : Colors.black.withValues(alpha: 0.10),
          blurRadius: 34,
          offset: const Offset(0, 12),
        ),
      ];

  // ---------------------------------------------------------------- أيقونات
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 26;

  /// أيقونات Material المخطّطة (Outlined) هي الافتراضي؛ الممتلئة للحالة النشطة فقط.
  static const IconData iconPrayer = Icons.mosque_outlined;
  static const IconData iconQuran = Icons.menu_book_outlined;
  static const IconData iconAthan = Icons.volume_up_outlined;
  static const IconData iconDate = Icons.calendar_today_outlined;

  // ---------------------------------------------------------------- الخطوط
  /// خط الواجهة: IBM Plex Sans Arabic (SIL OFL). اختير لأن حروفه العربية
  /// واضحة على المقاسات الصغيرة، وأرقامه وميله الهندسي يناسب هوية أخضر غامق/ذهبي،
  /// وفيه أوزان 400/500/600/700 تغطي السلّم كله بخط واحد.
  static const String font = 'PlexArabic';

  /// خط نصّ المصحف: عائلة `QuranMushaf`، وملفها في pubspec هو
  /// `assets/fonts/AmiriQuran.ttf`. (UthmanicHafs.otf لسه في pubspec لكنه
  /// مش خطّ المصحف: بيرسم U+06DF وU+06ED قرص أسود.)
  static const String quranFont = 'QuranMushaf';

  static TextStyle _s(double size, FontWeight w, {Color? color, double? height}) =>
      TextStyle(fontSize: size, fontWeight: w, fontFamily: font, color: color, height: height ?? 1.5);

  /// سلّم الخطوط: ٣٢/٢٢/١٨/١٥/١٣/١٢/١١.
  static TextTheme get textTheme => TextTheme(
        displaySmall: _s(32, FontWeight.w700, color: text, height: 1.25),
        headlineSmall: _s(22, FontWeight.w600, color: text, height: 1.3),
        titleLarge: _s(18, FontWeight.w600, color: text, height: 1.35),
        titleMedium: _s(15, FontWeight.w600, color: text, height: 1.4),
        bodyLarge: _s(15, FontWeight.w400, color: text, height: 1.6),
        bodyMedium: _s(13, FontWeight.w400, color: text, height: 1.6),
        bodySmall: _s(13, FontWeight.w400, color: muted, height: 1.55),
        labelLarge: _s(13, FontWeight.w600, color: text),
        labelMedium: _s(12, FontWeight.w500, color: muted),
        labelSmall: _s(11, FontWeight.w500, color: muted),
      );

  // -------------------------------------------------------------- أسطح جاهزة
  /// كارت عادي: سطح + حد رفيع + ظل خفيف.
  static BoxDecoration card({Color? color, bool highlighted = false}) => BoxDecoration(
        color: color ?? surface,
        borderRadius: radMd,
        border: Border.all(
          color: highlighted ? gold.withValues(alpha: 0.55) : border,
          width: highlighted ? 1.2 : 1,
        ),
        boxShadow: shadowSm,
      );

  /// ألوان اللوح الغامق (كروت الهيرو): النص فوقه فاتح في الوضعين.
  static List<Color> get panelGradient => dark
      ? const [MaabColors.green800, MaabColors.green700]
      : const [MaabColors.green900, MaabColors.green800];

  /// كارت «زجاجي»: طبقة شفافة فوق تدرّج، بحد ذهبي رفيع. يُستخدم مرة واحدة
  /// في الشاشة على الأكثر (بطاقة الصلاة القادمة) — مش لكل الأسطح.
  static BoxDecoration glass({double radius = rLg}) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? [
                  Colors.white.withValues(alpha: 0.10),
                  Colors.white.withValues(alpha: 0.03),
                ]
              : [
                  Colors.white.withValues(alpha: 0.75),
                  Colors.white.withValues(alpha: 0.35),
                ],
        ),
        border: Border.all(color: gold.withValues(alpha: 0.45), width: 1.2),
        boxShadow: shadowLg,
      );
}

