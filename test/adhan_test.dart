import 'dart:io';

import 'package:basair/data/adhan_library.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('الأصوات المضمّنة موجودة فعلًا في res/raw ومحمية في keep.xml', () {
    final keep = File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    expect(kAdhans, hasLength(7));
    for (final a in kAdhans) {
      expect(File('android/app/src/main/res/raw/${a.file}').existsSync(), isTrue, reason: a.file);
      expect(keep.contains('@raw/${a.raw}'), isTrue, reason: a.raw);
      expect(RegExp(r'^[a-z0-9_]+$').hasMatch(a.raw), isTrue);
      expect(a.name.trim().isNotEmpty, isTrue, reason: a.id);
      expect(a.license.trim().isNotEmpty, isTrue, reason: a.id);
      expect(a.page.isEmpty || a.page.startsWith('https://'), isTrue, reason: a.id);
      expect(a.id, a.raw, reason: 'المعرّف لازم يطابق اسم المورد');
    }
  });

  test('مفيش أي أثر للأصوات القديمة (ogg) في التطبيق', () {
    final leftovers = Directory('android/app/src/main/res/raw')
        .listSync()
        .map((e) => e.uri.pathSegments.last)
        .where((n) => n.endsWith('.ogg'))
        .toList();
    expect(leftovers, isEmpty);
    expect(
      Directory('assets/adhan')
          .listSync()
          .whereType<File>()
          .map((f) => f.path.split('/').last)
          .where((n) => n.endsWith('.ogg')),
      isEmpty,
    );
  });
}
