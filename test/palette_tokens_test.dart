import 'dart:io';

// فحص التوكنز نفسها: مفيش لون مثبّت في التدرّجات اللي بتشيل نصّ.
// التدرّج اللي كان بثلاث درجات كان بيقلب لون مختلف في نص الكارت لما
// اللوحة تتغيّر، فالكشف هنا على مستوى الكود مش على مستوى اللقطة.
import 'package:basair/theme/maab_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('تدرّج البطاقة الأساسية لون واحد', () {
    final colors = MaabGradients.cardGreen.colors.toSet();
    expect(colors.length, 1,
        reason: 'التدرّج فيه ${colors.length} ألوان: $colors');
    expect(MaabGradients.cardGreen.colors.first, MaabColors.green700,
        reason: 'البطاقة لازم تاخد لونها من التوكن الأساسي');
  });

  test('لون الأساس لكل وضع + الكارت لون واحد', () {
    expect(MaabPalette.light.primary, const Color(0xFF172B46));
    // كان التوقّع 0xFF3D3E2A وهو نفس surfaceAlt بالحرف: الكارت الأساسي كان
    // بلا أي حدود على خلفية surfaceAlt (١:١). التوقّع نفسه كان غلط.
    expect(MaabPalette.dark.primary, MaabColors.green700);
    for (final p in [MaabPalette.light, MaabPalette.dark]) {
      expect(p.primary, isNot(p.surfaceAlt),
          reason: 'primary وsurfaceAlt نفس اللون: الكارت يختفي');
      expect(p.primary, isNot(p.border),
          reason: 'primary وborder نفس اللون: الإطار يختفي');
      // الموقع بيستخدم توكن واحد --cardb (#E7E0D3) للحدود وللسطح البديل،
      // فالتساوي هنا مقصود. الحاجز اللي يهم باقي: primary لازم يبان على
      // الاتنين (فوق فوق).
      if (p.brightness == Brightness.dark) {
        expect(p.surfaceAlt, isNot(p.border),
            reason: 'surfaceAlt وborder نفس اللون');
      }
    }
    // التدرّج الأساسي معرّف مرة واحدة في MaabGradients.cardGreen، واللون
    // الأساسي في اللوحة لازم يطابقه في الوضعين — وإلا يبقى فيه تعريفين.
    for (final p in [MaabPalette.light, MaabPalette.dark]) {
      expect(MaabGradients.cardGreen.colors.toSet(), {p.primary},
          reason: 'تدرّج الكارت مش مطابق لـprimary');
    }
  });

  test('تدرّج بطاقة الصلاة من التوكنز', () {
    final c = MaabGradients.heroGreen.colors;
    expect(c, [MaabColors.green800, MaabColors.green900]);
  });

  test('اللوحة الفاتحة مطابقة للوحة المختارة', () {
    const p = MaabPalette.light;
    expect(p.bg, const Color(0xFFF5F0E6));
    expect(p.surface, const Color(0xFFFFFFFF));
    expect(p.surfaceAlt, const Color(0xFFE7E0D3));
    expect(p.text, const Color(0xFF263449));
    expect(p.text2, const Color(0xFF3A4A61));
    expect(p.goldInk, const Color(0xFF172B46));
  });

  test('اللوحة الغامقة مطابقة للوحة المختارة', () {
    const p = MaabPalette.dark;
    expect(p.bg, const Color(0xFF0E1A2B));
    expect(p.surface, const Color(0xFF172B46));
    expect(p.surfaceAlt, const Color(0xFF1E3554));
    expect(p.text, const Color(0xFFF5F0E6));
    expect(p.goldInk, const Color(0xFFDDC99D));
  });

  test('MaabText من غير ألوان مثبّتة (بيستخدم في الوضعين)', () {
    final src = File('lib/theme/maab_theme.dart').readAsStringSync();
    final start = src.indexOf('class MaabText {');
    expect(start, greaterThan(0));
    final end = src.indexOf('\nclass ', start + 10);
    final body = src.substring(start, end == -1 ? src.length : end);
    // اللون المثبّت هو اللي بيتكتب من MaabColors جوّه الستايل نفسه.
    final pinned = RegExp(r'color:\s*MaabColors\.').allMatches(body).length;
    expect(pinned, 0,
        reason: 'MaabText فيه $pinned لون مثبّت — هيبان غلط في الوضع الغامق');
  });
}
