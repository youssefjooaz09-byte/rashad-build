import 'package:flutter/material.dart';

import 'design.dart';
import 'maab_theme.dart';
import 'palette.dart';

/// الاسم القديم للثيم. الثيم الحقيقي بقى في [MaabTheme] وبيتبنى من
/// [MaabPalette] (لوحة لكل وضع)، والملف ده بيوصّل الاسم القديم عليه
/// وبيخلّي توكنز [D] و [T] متزامنة مع الوضع المختار.
class AppTheme {
  /// خط الواجهة من نظام التصميم.
  static String get uiFont => D.font;

  /// خط نص القرآن (ثابت).
  static const quranFont = 'QuranMushaf';

  static ThemeData light() {
    D.apply(false);
    T.apply(false);
    return MaabTheme.light();
  }

  static ThemeData dark() {
    D.apply(true);
    T.apply(true);
    return MaabTheme.dark();
  }

  /// الثيم حسب الوضع المطلوب (بيضبط ألوان D و T قبل البناء).
  static ThemeData build(bool isDark) => isDark ? dark() : light();
}
