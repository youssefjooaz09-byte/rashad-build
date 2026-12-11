import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:basair/data/egypt_reciters.dart';

/// كل مقطع لازم يطلع بالسورة الصح: رقم صريح في الكتالوج (`sn`) للشيخ
/// محمد صديق المنشاوي، والعنوان المعروض «سورة <الاسم>» من غير أرقام غريبة.
void main() {
  late List<EgyptReciter> reciters;
  late EgyptReciter minshawi;

  setUpAll(() {
    final body = File('assets/data/egypt_reciters.json').readAsStringSync();
    reciters = EgyptReciters.parse(body);
    minshawi = reciters.firstWhere((r) => r.name == 'محمد صديق المنشاوي');
  });

  test('المنشاوي: كل مقطع برقم صريح بيطلع بنفس السورة', () {
    var withSn = 0;
    for (final t in minshawi.tracks) {
      if (t.sn == 0) continue;
      withSn++;
      expect(t.surahNo, t.sn, reason: t.title);
      expect(t.displayTitle, startsWith('سورة '), reason: t.title);
    }
    expect(withSn, greaterThanOrEqualTo(2000));
    // كل مقاطع المنشاوي بقى ليها رقم سورة صريح: اتشال منها ٣ مش تلاوات
    // (ملف ٤ ثواني، ومقطع تفسير، والمصحف كامل في ملف واحد).
    expect(withSn, minshawi.tracks.length);
  });

  test('المنشاوي: كل مجموعة بتغطي ١١٤ سورة بالظبط', () {
    final byGroup = <String, Set<int>>{};
    for (final t in minshawi.tracks) {
      if (t.surahNo == 0) continue;
      byGroup.putIfAbsent(t.group, () => <int>{}).add(t.surahNo);
    }
    expect(byGroup.length, greaterThanOrEqualTo(4));
    for (final e in byGroup.entries) {
      if (e.value.length > 100) expect(e.value.length, 114, reason: e.key);
    }
  });

  test('مفيش أرقام إنجليزية في العناوين ولا في سطر التفاصيل', () {
    final western = RegExp(r'[0-9]');
    for (final t in minshawi.tracks) {
      expect(western.hasMatch(t.displayTitle), isFalse,
          reason: t.displayTitle);
      expect(western.hasMatch(t.details), isFalse, reason: t.details);
    }
  });

  test('نطاق الآيات في حدود عدد آيات السورة', () {
    const counts = <int>[
      7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
      111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
      54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
      49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52,
      44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19,
      26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3,
      6, 3, 5, 4, 5, 6,
    ];
    for (final r in reciters) {
      for (final t in r.tracks) {
        if (t.surahNo == 0 || t.ayahFrom == 0) continue;
        expect(t.ayahFrom, lessThanOrEqualTo(counts[t.surahNo - 1]),
            reason: '${r.name}: ${t.displayTitle}');
      }
    }
  });

  test('السطر الصغير نضيف: مفيش منتديات ولا كلام تسويق ولا اسم الشيخ', () {
    const banned = <String>[
      'منتدى', 'فرسان', 'إسلام ويب', 'اسلام ويب', 'موقع', 'شبكة', 'جودة',
      'رهيب', 'تحميل', 'رابط', 'تورنت', 'كامل', 'المنشاوي', 'المنشاوى',
      'محمد', 'صديق', 'الشيخ', 'فضيلة', 'تلاوة', 'خاشعة', 'mp3',
    ];
    for (final t in minshawi.tracks) {
      for (final w in banned) {
        expect(t.details.contains(w), isFalse, reason: '${t.details} :: $w');
      }
      expect(t.details.length, lessThanOrEqualTo(70), reason: t.details);
    }
  });

  test('رقم أول الاسم في مجموعات «N تلاوات» مش رقم سورة', () {
    final byTitle = {for (final t in minshawi.tracks) t.title: t};
    const want = <String, int>{
      '4 التوبة': 9,
      '3 البقرة': 2,
      '5 الرحمن': 55,
      '1 الاسراء التين العلق والتكاثر تلاوة نادرة مسجد البنية بغداد 1977': 17,
    };
    want.forEach((title, sn) {
      final t = byTitle[title];
      expect(t, isNotNull, reason: title);
      expect(t!.sn, sn, reason: title);
      expect(t.displayTitle, startsWith('سورة '), reason: title);
    });
    // «023 الأنبياء» اتسمعت: الملف سورة المؤمنون، فاتصحح الاسم والرقم.
    final mun = minshawi.tracks.where((t) => t.title.startsWith('023 المؤمنون'));
    expect(mun, isNotEmpty);
    expect(mun.first.sn, 23);
    expect(mun.first.displayTitle, 'سورة المؤمنون');
  });

  test('مفيش اسم سورة متكرر بنفس الرقم غلط (٤٧ مش كل عنوان)', () {
    // «محمد» اسم سورة واسم الشيخ: كان بيخلّي عناوين كتير تطلع سورة ٤٧.
    final m47 = minshawi.tracks.where((t) => t.surahNo == 47).toList();
    expect(m47.length, lessThan(40));
  });
}
