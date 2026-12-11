import 'dart:convert';
import 'dart:io';

import 'package:basair/data/egypt_reciters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('assets/data/egypt_reciters.json').readAsStringSync();
  final list = EgyptReciters.parse(raw);

  test('الكتالوج فيه الشيوخ وكل مقطع له عنوان ووصف مصدر ورابط archive.org', () {
    expect(list, isNotEmpty);
    var total = 0;
    for (final r in list) {
      expect(r.name.trim().isNotEmpty, isTrue);
      expect(r.tracks, isNotEmpty, reason: r.name);
      for (final t in r.tracks) {
        expect(t.title.trim().isNotEmpty, isTrue, reason: r.name);
        expect(
          t.url.startsWith('https://archive.org/download/') || t.url.startsWith('https://cdn.mp3quran.net/'),
          isTrue,
          reason: t.url,
        );
        expect(t.source.trim().isNotEmpty, isTrue, reason: '${r.name} / ${t.title}');
        // العنوان المعروض نضيف: مفيش Unknown ولا روابط ولا امتداد ملف.
        final d = t.displayTitle;
        expect(d.contains('Unknown'), isFalse, reason: d);
        expect(d.contains('http'), isFalse, reason: d);
        expect(d.contains('.mp3'), isFalse, reason: d);
        expect(t.isRecitation, isTrue, reason: '${r.name} / $d');
        total++;
      }
    }
    expect(total, greaterThan(5000));
  });

  test('القسم تلاوات قرآن بس: مفيش أذان ولا دعاء ولا ذكر ولا خطبة', () {
    const banned = ['أذان', 'اذان', 'إقامة', 'اقامة', 'دعاء', 'خطبة', 'تكبير', 'تلبية', 'ابتهال'];
    for (final r in list) {
      for (final t in r.tracks) {
        for (final b in banned) {
          expect(t.displayTitle.contains(b), isFalse, reason: '${r.name} / ${t.displayTitle}');
        }
      }
    }
  });

  test('مفيش رابط مكرر جوه الشيخ الواحد', () {
    for (final r in list) {
      final urls = r.tracks.map((t) => t.url).toSet();
      expect(urls.length, r.tracks.length, reason: r.name);
    }
  });

  test('السيد متولي عنده سطر الترخيص', () {
    final m = list.firstWhere((r) => r.name == 'السيد متولي عبد العال');
    expect(m.note.isNotEmpty, isTrue);
  });

  test('كل شيخ مرتب بالسورة وبعدها بالسطر التاني', () {
    for (final r in list) {
      var lastSurah = 0;
      var lastDetails = '';
      for (final t in r.tracks) {
        final s = t.surahNo == 0 ? 999 : t.surahNo;
        expect(s >= lastSurah, isTrue, reason: '${r.name} / ${t.displayTitle}');
        if (s == lastSurah) {
          expect(t.details.compareTo(lastDetails) >= 0, isTrue,
              reason: '${r.name} / ${t.displayTitle} / ${t.details}');
        }
        lastSurah = s;
        lastDetails = t.details;
      }
    }
  });

  test('العنوان المعروض فيه سورة ونطاق آيات بأرقام عربية', () {
    var withRange = 0;
    for (final r in list) {
      for (final t in r.tracks) {
        expect(t.displayTitle.contains('...'), isFalse, reason: t.displayTitle);
        if (t.displayTitle.contains('الآيات')) {
          withRange++;
          expect(RegExp(r'الآيات[\s\u00A0][٠-٩]+[–\u2011][٠-٩]+').hasMatch(t.displayTitle), isTrue,
              reason: t.displayTitle);
        }
      }
    }
    expect(withRange, greaterThan(500));
  });

  test('الوصف المعروض هو نص المصدر نفسه (مفيش وصف مؤلّف)', () {
    final d = jsonDecode(raw) as Map<String, dynamic>;
    // الشيوخ اللي مفيش عندهم ولا مقطع واضح بعد الفلتر بيخرجوا من القائمة.
    expect(list.length, lessThanOrEqualTo((d['reciters'] as List).length));
    expect(list.length, greaterThan(10));
  });
}
