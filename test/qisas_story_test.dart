import 'package:flutter_test/flutter_test.dart';

import 'package:basair/features/qisas/qisas_story_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الحكايات المشروحة ليها نص ومصدر تفسير', () async {
    final all = await QisasStoryText.load();
    expect(all, isNotEmpty);
    for (final s in all) {
      expect(s.paras.length, greaterThanOrEqualTo(3), reason: s.id);
      expect(s.src, isNotEmpty, reason: s.id);
      for (final p in s.paras) {
        expect(p.trim().length, greaterThan(60), reason: s.id);
      }
    }
  });

  test('مفيش حكاية مكررة بنفس المعرّف', () async {
    final all = await QisasStoryText.load();
    final ids = all.map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
  });
}
