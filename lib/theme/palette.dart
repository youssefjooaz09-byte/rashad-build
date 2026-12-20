import 'package:flutter/material.dart';

import 'design.dart';

/// طبقة الأسماء القديمة (T) فوق نظام التصميم (D).
///
/// الشاشات القديمة لسه بتقرأ `T.*`، وكل قيمة هنا بتتاخد من توكنز [D] بعد
/// `D.apply(...)`. يعني مفيش لون جديد بيتعرّف هنا: المصدر الوحيد هو
/// `lib/theme/design.dart` و`docs/DESIGN_SYSTEM.md`.
///
/// المعنى الجديد للأسماء:
/// - `green` = حبر العلامة (أخضر غامق في الفاتح، عاجي في الغامق) — للنصوص والعناوين.
/// - `accent` = الذهبي للنص والأيقونات المميّزة (goldInk في الفاتح لضمان التباين).
/// - `greenDeep` / `greenGradient` = لوح غامق أخضر غامق للنصوص الفاتحة فوقه.
class T {
  T._();

  /// الوضع الحالي: false = فاتح، true = غامق.
  static bool dark = false;

  // ---- الخلفيات والسطوح ----
  static Color bg = D.bg;
  static Color deep = D.bg;
  static Color card = D.surface;
  static Color hero = D.surfaceAlt;
  static Color line = D.border;

  // ---- حبر العلامة ----
  static Color green = D.text;
  static Color greenDeep = D.bg;
  static Color greenSoft = const Color(0xFFE8EDF3);

  /// لون النص/الأيقونة فوق اللوح الغامق: عاجي في الوضعين لأن اللوح غامق دايمًا.
  static Color onGreen = const Color(0xFFF5F7FA);

  /// لون النص فوق اللوح الغامق (hero) — فاتح في الوضعين.
  static Color onHero = const Color(0xFFF5F7FA);

  /// اللمسة الذهبية فوق اللوح الغامق.
  static Color heroAccent = D.gold;

  /// نصّ/أيقونة فوق الذهبي: أخضر غامق غامق في الوضعين، لأن الذهبي فاتح في الوضعين
  /// (‏T.bg كان بيتحسب هنا، وفي الفاتح كان بيطلع عاجي على ذهبي = 2.96:1).
  static const Color onGold = Color(0xFF101C2C);

  // ---- الذهبي ----
  static Color gold = D.gold;
  static Color goldInk = D.goldInk;
  static Color goldSoft = const Color(0xFFE8EDF3);

  // ---- اللمسة ----
  static Color accent = D.goldInk;
  static Color accentSoft = const Color(0xFFE8EDF3);
  static Color accentDark = D.goldInk;

  // ---- النصوص ----
  static Color text = D.text;
  static Color muted = D.muted;

  // ---- الحالات ----
  static Color success = D.success;
  static Color danger = D.danger;

  /// يضبط كل الألوان على الوضع المطلوب. بيتنادى قبل بناء الثيم.
  static void apply(bool isDark) {
    D.apply(isDark);
    dark = isDark;
    bg = D.bg;
    deep = D.bg;
    card = D.surface;
    hero = D.surfaceAlt;
    line = D.border;
    green = D.text;
    greenDeep = D.bg;
    // تشميع الذهبي الشفّاف فوق الأخضر الغامق كان بيطلع رمادي موحّل، فبقى لون ثابت
    // لكل وضع: عاجي مذهّب في الفاتح، أخضر غامق مرتفع في الغامق.
    greenSoft = isDark ? const Color(0xFF2A4258) : const Color(0xFFE8EDF3);
    onGreen = const Color(0xFFF5F7FA);
    onHero = const Color(0xFFF5F7FA);
    heroAccent = D.gold;
    gold = D.gold;
    goldInk = D.goldInk;
    goldSoft = isDark ? const Color(0xFF2A4258) : const Color(0xFFE8EDF3);
    accent = D.goldInk;
    accentSoft = isDark ? const Color(0xFF2A4258) : const Color(0xFFE8EDF3);
    accentDark = D.goldInk;
    text = D.text;
    muted = D.muted;
    success = D.success;
    danger = D.danger;
  }

  // ---- التدرّجات ----
  static LinearGradient get goldGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [gold, goldInk],
      );

  /// لوح غامق أخضر غامق: النص فوقه فاتح في الوضعين.
  static LinearGradient get greenGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: D.panelGradient,
      );

  static LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [hero, card],
      );

  static LinearGradient get bgGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bg, bg],
      );
}

