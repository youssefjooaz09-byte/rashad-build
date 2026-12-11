// ============================================================================
//  رشاد — نظام التصميم / Design tokens
//  ملف جاهز للنسخ إلى lib/theme/maab_theme.dart
//  الخطوط: IBM Plex Sans Arabic (واجهة)، Amiri (قرآن/حديث/دعاء)، Aref Ruqaa (الشعار)
//  الأيقونات: Material Symbols Outlined
// ============================================================================
import 'package:flutter/material.dart';

// ---------------------------------------------------------------- الألوان
class MaabColors {
  MaabColors._();

  // الكحلي (لوحة الموقع)
  static const green900 = Color(0xFF0E1A2B); // كحلي غامق — خلفية الوضع الغامق (من الموقع)
  static const green800 = Color(0xFF172B46); // كحلي — سطح الوضع الغامق
  static const green700 = Color(0xFF172B46); // الأساسي (primary) — كحلي الموقع
  static const green600 = Color(0xFF1E3554); // كحلي أفتح قليلًا

  // الذهبي
  static const gold700 = Color(0xFF172B46); // نصّ الذهبي في الوضع الفاتح = كحلي الموقع (زي body.light a)
  static const gold600 = Color(0xFF172B46); // نفس السبب
  static const gold500 = Color(0xFFC5A66A); // ذهبي أساسي (للحدود والأيقونات)
  static const gold400 = Color(0xFFDDC99D); // ذهبي فاتح (نصّ على الأخضر)
  static const gold200 = Color(0xFFEFE3C8); // ذهبي باهت (خلفية أيقونة)
  static const copper = Color(0xFFB08A5A); // نحاسي — نحاسي الموقع

  // المحايدات
  static const ivory = Color(0xFFF5F0E6); // كريمي الموقع — خلفية الشاشة الفاتحة
  static const paper = Color(0xFFFFFFFF); // ورقي — سطح البطاقة
  static const line = Color(0xFFE7E0D3); // الحدود
  static const lineStrong = Color(0xFFD8CFBD);
  static const ink = Color(0xFF263449); // نصّ أساسي — كحلي الموقع
  static const ink2 = Color(0xFF3A4A61); // نصّ ثانوي
  static const muted = Color(0xFF555E6A); // نصّ خافت — أغمق قليلًا من #77808C بتاع الموقع عشان يعدّي 4.5:1 على الكريمي والـcardb
  static const onGreen = Color(0xFFF5F0E6); // نصّ كريمي على الكحلي

  // الدلالات
  static const ok = Color(0xFF1E6B52);
  static const warn = Color(0xFFB9772B);
  static const bad = Color(0xFFB3261E);
}

// ---------------------------------------------------------------- التدرّجات
class MaabGradients {
  MaabGradients._();

  /// خلفية البطاقة الخضراء الغامقة الكبيرة
  static const cardGreen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    // لون أساسي واحد ثابت يتبع التوكنز. كان تدرّجًا بثلاث درجات، والدرجة
    // الوسطى والأخيرة كانت ألوانًا مثبّتة، فالكارت ماكانش يتبع اللوحة
    // (بان في البدائل: زيتوني بيقلب كحلي في نص الكارت).
    colors: [MaabColors.green700, MaabColors.green700],
  );

  /// بطاقة الصلاة القادمة الغامقة (زي المرجع: أخضر شبه أسود)
  static const heroGreen = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [MaabColors.green800, MaabColors.green900],
  );

  /// الزر الذهبي — من توكنز الذهبي والنحاسي، مفيش أكواد صريحة.
  static const buttonGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [MaabColors.gold400, MaabColors.gold500, MaabColors.copper],
    stops: [0.0, 0.6, 1.0],
  );

  /// شريط التقدّم
  static const progress = LinearGradient(
    colors: [MaabColors.copper, MaabColors.gold500],
  );

  /// وهج زر التشغيل (RadialGradient، بلا BackdropFilter) — من gold500.
  static final playGlow = RadialGradient(
    colors: [
      MaabColors.gold500.withValues(alpha: 0.25),
      MaabColors.gold500.withValues(alpha: 0),
    ],
  );
}

// ---------------------------------------------------------------- الخطوط
class MaabFonts {
  /// خط المصحف — Amiri Quran. ملف UthmanicHafs المرفق بيرسم علامتَي الضبط
  /// U+06DF وU+06ED كقرص أسود كبير بدل الحركة الصغيرة، فمش صالح للصفحة.
  static const mushaf = 'QuranMushaf';
  MaabFonts._();
  static const ui = 'Tajawal'; // خطّ الموقع للنصّ (body{font-family:'Tajawal','Cairo'})
  static const scripture = 'Amiri';

  /// عناوين وأزرار الموقع: Alexandria (الموقع بيستخدمها في h1..h4 و.btn)
  static const heading = 'Alexandria';
  static const brand = 'ArefRuqaa';
  static const icons = 'MaterialSymbolsOutlined';
}

/// إعدادات نص الموقع اللي بتتغيّر من صفحة الإعدادات: خط النص وتباعد الأسطر.
/// القيم دي بتتحط من AppState وقت التحميل، والثيم بيتبني عليها.
class MaabTextPrefs {
  MaabTextPrefs._();
  /// خط النص القرآني (القرآن والأحاديث والقصص). الافتراضي أميري.
  static String family = MaabFonts.scripture;
  /// خط بقية نص الموقع. null = خط الموقع الافتراضي (Tajawal).
  static String? bodyFamily;
  /// تباعد الأسطر: ١ = الافتراضي، أقل = ضيّق، أكبر = واسع.
  static double lineScale = 1.0;
}

class MaabText {
  MaabText._();

  // مفيش لون مثبّت هنا عن قصد: الستايلات دي بتستخدم في الوضعين، وأي لون
  // مثبّت (ink/gold600) بيبان غلط في الغامق. كل استخدام بيلوّن من اللوحة
  // بـ copyWith(color: pal.…) أو بيورّث لون النصّ المحيط.

  /// «رشاد» في الشعار
  static const wordmark = TextStyle(
    fontFamily: MaabFonts.brand,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 34,
    height: 1.0,
  );

  /// عنوان القسم الكبير داخل الشاشة (22/600)
  static const h1 = TextStyle(
    fontFamily: MaabFonts.heading,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 22,
    fontWeight: FontWeight.w600,
  );

  /// عنوان شريط التطبيق (19/600)
  static const screenTitle = TextStyle(
    fontFamily: MaabFonts.heading,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 19,
    fontWeight: FontWeight.w600,
  );

  /// عنوان بطاقة كبيرة (16.5/600)
  static const cardTitle = TextStyle(
    fontFamily: MaabFonts.heading,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 16.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );

  /// عنوان صغير / صفّ قائمة (13.5/600)
  static const smallTitle = TextStyle(
    fontFamily: MaabFonts.heading,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  /// نصّ واجهة (12.5/500)
  static const body = TextStyle(
    fontFamily: MaabFonts.ui,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.6,
  );

  /// تسمية (11/500)
  static const label = TextStyle(
    fontFamily: MaabFonts.ui,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.5,
  );

  /// دقيق (9.5/500)
  static const micro = TextStyle(
    fontFamily: MaabFonts.ui,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 9.5,
    fontWeight: FontWeight.w500,
    height: 1.5,
  );

  /// نصّ قرآني (Amiri 15.5 / 1.95)
  static const quran = TextStyle(
    fontFamily: MaabFonts.scripture,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 15.5,
    height: 1.95,
  );

  /// حديث أو دعاء (Amiri 13 / 1.85)
  static const hadith = TextStyle(
    fontFamily: MaabFonts.scripture,
    fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
    fontSize: 13,
    height: 1.85,
  );
}

class MaabSpace {
  MaabSpace._();
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 14.0;
  static const lg = 18.0; // حافة الشاشة الأفقية
  static const xl = 24.0; // فاصل بين أقسام
}

// ---------------------------------------------------------------- الزوايا
class MaabRadius {
  MaabRadius._();
  static const pill = 999.0;
  static const xl = 28.0; // أوراق سفلية
  static const card = 22.0;
  static const md = 16.0;
  static const button = 14.0;
  static const iconButton = 13.0;
  static const sm = 12.0;
}

// ---------------------------------------------------------------- الظلال
/// الظلال: أسود بشفافية، مش ألوان من لوحات قديمة (#07142A كحلي، #052E22 أخضر).
class MaabShadow {
  MaabShadow._();
  static final card = [
    BoxShadow(
        color: Colors.black.withValues(alpha: 0.07),
        blurRadius: 16,
        offset: const Offset(0, 5)),
  ];
  static final cardGreen = [
    BoxShadow(
        color: Colors.black.withValues(alpha: 0.22),
        blurRadius: 34,
        offset: const Offset(0, 14)),
  ];
  static final goldButton = [
    BoxShadow(
        color: MaabColors.gold500.withValues(alpha: 0.35),
        blurRadius: 18,
        offset: const Offset(0, 6)),
  ];
}

// ---------------------------------------------------------------- القياسات
class MaabSize {
  MaabSize._();
  static const screenWidth = 390.0; // التصميم مرسوم على 390×844
  static const screenHeight = 844.0;
  static const statusBar = 44.0;
  static const appBar = 56.0;
  static const navBar = 84.0;
  static const iconButton = 38.0;
  static const chipHeight = 32.0;
  static const buttonHeight = 48.0;
  static const cardLargeHeight = 132.0;
  static const cardSmallHeight = 108.0;
  static const cardGap = 12.0;
  static const iconLarge = 44.0;
  static const iconSmall = 36.0;
  static const progressBar = 6.0;
}

// ---------------------------------------------------------------- لوحة الألوان
/// ألوان الوضعين في مكان واحد. الثيم بيتبنى من اللوحة، والشاشات بتقرأ منها،
/// فمفيش لون نصّ متثبّت على وضع واحد. نسب التباين مكتوبة عند كل لون
/// (النسبة محسوبة على أسوأ خلفية بيظهر عليها: surfaceAlt).
class MaabPalette {
  const MaabPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.text2,
    required this.muted,
    required this.primary,
    required this.gold,
    required this.goldInk,
    required this.border,
    required this.onGreen,
    required this.ok,
    required this.bad,
  });

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color text; // نصّ أساسي — التباين يُعاد قياسه باختبار التباين بعد تغيير اللوحة
  final Color text2; // نصّ ثانوي
  final Color muted; // نصّ خافت

  /// لون الأساس (الأسطح الخضرا اللي شايلة نصّ). القيمة #4B4A24 في الوضعين
  /// عشان يبان على الخلفية #1C1D12 في الغامق وعلى العاجي في الفاتح.
  /// تدرّج الكارت الأساسي معرّف في [MaabGradients.cardGreen] ومربوط بالقيمة
  /// دي باختبار في palette_tokens_test.
  final Color primary;

  final Color gold; // الذهبي للزينة والحدود
  final Color goldInk; // الذهبي للنصّ والأيقونة
  final Color border;
  final Color onGreen; // نصّ فوق الأخضر الغامق، ثابت في الوضعين
  final Color ok;
  final Color bad;

  bool get isDark => brightness == Brightness.dark;

  static const light = MaabPalette(
    brightness: Brightness.light,
    bg: MaabColors.ivory,
    surface: MaabColors.paper,
    surfaceAlt: Color(0xFFE7E0D3),
    text: MaabColors.ink,
    text2: MaabColors.ink2,
    primary: MaabColors.green700,
    // أغمق من MaabColors.muted (‏#7C899B كان 3.3:1 على العاجي، أقل من 4.5)
    muted: MaabColors.muted,
    gold: MaabColors.gold500,
    // الموقع بيستخدم الذهبي للنصّ على الأسطح الغامقة بس؛ في الوضع الفاتح
    // بيلجأ للكحلي: body.light a{color:#172B46} و h2.sec{color:var(--purple)}
    // و--purple في light.css = #172B46. فده لون الموقع، مش لون من عندي.
    goldInk: Color(0xFF172B46),
    border: MaabColors.line,
    onGreen: MaabColors.onGreen,
    ok: MaabColors.ok,
    bad: MaabColors.bad,
  );

  static const dark = MaabPalette(
    brightness: Brightness.dark,
    bg: MaabColors.green900,
    surface: MaabColors.green800,
    // green700 مش سطح للنصّ في الوضع الغامق: النصّ عليه كان بينزل لـ٣.٥–٣.٩:١.
    // أي سطح شايل نصّ بيقعد على green800، وgreen700 يفضل للأيقونات والحدود.
    surfaceAlt: Color(0xFF1E3554),
    text: MaabColors.onGreen,
    text2: Color(0xFFC2BFA6),
    // primary كان مساوي لـsurfaceAlt (٣د٣ﻫ٢أ) فالكارت الأساسي ما كانش له أي
    // فرق عن الكروت العادية؛ بقى green700 (نفس أساس الوضع الفاتح).
    primary: MaabColors.green700,
    muted: Color(0xFFCFDCD2),
    gold: MaabColors.gold500,
    goldInk: Color(0xFFDDC99D),
    // والحدود كانت هي نفس السطح (١.٠٠:١ يعني مش باينة)؛ بقيت أفتح:
    // ٢.٦١:١ على surface و١.٩٩:١ على surfaceAlt.
    border: Color(0xFF6A6B4A),
    onGreen: MaabColors.onGreen,
    // نفس قيم D.success / D.danger في الوضع الغامق — مصدر واحد.
    ok: Color(0xFF4FB08C),
    bad: Color(0xFFE4796F),
  );
}

// ---------------------------------------------------------------- الثيم
class MaabTheme {
  MaabTheme._();

  /// لوحة الوضع الحالي من الـ context — للشاشات اللي بترسم بنفسها.
  static MaabPalette paletteOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? MaabPalette.dark
          : MaabPalette.light;

  static ThemeData light() => _build(MaabPalette.light);

  static ThemeData dark() => _build(MaabPalette.dark);

  /// كل نمط نصّ في M3 متعرّف هنا بلون من اللوحة. مفيش نمط سايب يرجع
  /// للافتراضي، لأن الافتراضي أسود ومش شايف نفسه في الوضع الغامق.
  static TextTheme textTheme(MaabPalette p) {
    TextStyle s(
      double size,
      FontWeight w, {
      String? family,
      Color? color,
      double height = 1.55,
    }) =>
        TextStyle(
          fontFamily: family == MaabFonts.scripture
              ? MaabTextPrefs.family
              : (family ?? MaabTextPrefs.bodyFamily ?? MaabFonts.ui),
          fontSize: size,
          fontWeight: w,
          height: height * MaabTextPrefs.lineScale,
          color: color ?? p.text,
        );
    return TextTheme(
      displayLarge:
          s(34, FontWeight.w700, family: MaabFonts.scripture, height: 1.6),
      displayMedium:
          s(28, FontWeight.w700, family: MaabFonts.scripture, height: 1.6),
      displaySmall: s(24, FontWeight.w700, height: 1.5),
      headlineLarge: s(24, FontWeight.w700, height: 1.35),
      headlineMedium: s(22, FontWeight.w700, height: 1.35),
      headlineSmall: s(22, FontWeight.w600, height: 1.35),
      titleLarge: s(19, FontWeight.w600, height: 1.35),
      titleMedium: s(16.5, FontWeight.w600, height: 1.4),
      titleSmall: s(15, FontWeight.w600, height: 1.45),
      bodyLarge: s(15, FontWeight.w400, height: 1.6),
      bodyMedium: s(13.5, FontWeight.w400, color: p.text2, height: 1.6),
      bodySmall: s(12, FontWeight.w400, color: p.muted),
      labelLarge: s(14, FontWeight.w600),
      labelMedium: s(12, FontWeight.w500, color: p.text2),
      labelSmall: s(11, FontWeight.w500, color: p.muted),
    );
  }

  static ThemeData _build(MaabPalette p) {
    final text = textTheme(p);
    final scheme = ColorScheme.fromSeed(
      seedColor: MaabColors.gold500,
      brightness: p.brightness,
    ).copyWith(
      primary: p.isDark ? MaabColors.gold500 : MaabColors.green800,
      onPrimary: p.isDark ? MaabColors.green900 : MaabColors.onGreen,
      secondary: p.gold,
      onSecondary: p.isDark ? MaabColors.green900 : MaabColors.ink,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.text2,
      surfaceContainerHighest: p.surfaceAlt,
      surfaceContainerHigh: p.surfaceAlt,
      surfaceContainer: p.surface,
      secondaryContainer: p.surfaceAlt,
      onSecondaryContainer: p.text,
      tertiaryContainer: p.surfaceAlt,
      onTertiaryContainer: p.text,
      primaryContainer: p.gold.withValues(alpha: p.isDark ? 0.18 : 0.14),
      onPrimaryContainer: p.isDark ? p.goldInk : p.goldInk,
      outline: p.border,
      outlineVariant: p.border,
      error: p.bad,
      onError: p.isDark ? MaabColors.green900 : MaabColors.onGreen,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      fontFamily: MaabFonts.ui,
      fontFamilyFallback: const ['Amiri', 'QuranMushaf'],
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      textTheme: text,
      primaryTextTheme: text,
      iconTheme: IconThemeData(color: p.text2, size: 22),
      primaryIconTheme: IconThemeData(color: p.text),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleLarge?.copyWith(color: p.text),
        iconTheme: IconThemeData(color: p.text),
        // أزرار الشريط بتظهر ذهبية في الوضعين — كانت بتطلع رمادية باهتة.
        actionsIconTheme: IconThemeData(color: p.goldInk),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MaabRadius.card),
          side: BorderSide(color: p.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, MaabSize.buttonHeight),
          backgroundColor: p.isDark ? MaabColors.gold500 : MaabColors.green800,
          foregroundColor:
              p.isDark ? MaabColors.green900 : MaabColors.onGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MaabRadius.button),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.isDark ? MaabColors.gold500 : MaabColors.green800,
          foregroundColor:
              p.isDark ? MaabColors.green900 : MaabColors.onGreen,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MaabRadius.button),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.goldInk,
          side: BorderSide(color: p.gold.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MaabRadius.button),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.goldInk,
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceAlt,
        side: BorderSide(color: p.border),
        shape: const StadiumBorder(),
        labelStyle: text.labelSmall?.copyWith(fontSize: 11.5, color: p.text2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: MaabSize.navBar,
        backgroundColor: p.isDark ? MaabColors.green900 : MaabColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: p.text2)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.goldInk,
        textColor: p.text,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.gold,
        thumbColor: p.gold,
        inactiveTrackColor: p.border,
        valueIndicatorColor: p.isDark ? MaabColors.green700 : MaabColors.green800,
        valueIndicatorTextStyle: text.labelSmall?.copyWith(color: p.onGreen),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.bg : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.gold : p.border,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.transparent : p.border,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.gold,
        linearTrackColor: p.border,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge?.copyWith(color: p.text),
        contentTextStyle: text.bodyMedium?.copyWith(color: p.text2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MaabRadius.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(MaabRadius.xl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? MaabColors.green700 : MaabColors.green800,
        contentTextStyle: text.bodyMedium?.copyWith(color: MaabColors.onGreen),
        actionTextColor: MaabColors.gold400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MaabRadius.md),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.goldInk,
        unselectedLabelColor: p.text2,
        indicatorColor: p.gold,
        dividerColor: p.border,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceAlt,
        hintStyle: text.bodyMedium?.copyWith(color: p.muted),
        labelStyle: text.bodyMedium?.copyWith(color: p.text2),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MaabRadius.md),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MaabRadius.md),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MaabRadius.md),
          borderSide: BorderSide(color: p.gold),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: text.bodyMedium?.copyWith(color: p.text),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.isDark ? MaabColors.green700 : MaabColors.green800,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.labelSmall?.copyWith(color: MaabColors.onGreen),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(p.gold.withValues(alpha: 0.5)),
      ),
    );
  }
}

