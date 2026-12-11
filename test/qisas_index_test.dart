// فهرس القصص: المضمّن في الـAPK لازم يطابق اللي على الموقع، والفهرس
// بيتنزّل من الموقع عند التشغيل عشان القصص الجديدة توصل من غير نسخة جديدة.
import 'dart:convert';
import 'dart:io';

import 'package:basair/data/qisas_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => QisasRepo.allowRemote = false);

  test('الفهرس المضمّن فيه ١٦ قصة و١١٦ مقطع بملف ومدة', () {
    final raw = jsonDecode(File('assets/data/qisas.json').readAsStringSync())
        as Map<String, dynamic>;
    final stories = raw['stories'] as List;
    expect(stories.length, 16);
    var parts = 0;
    for (final s in stories) {
      final m = s as Map<String, dynamic>;
      expect(m['id'], isA<String>());
      expect(m['title_ar'], isA<String>());
      final ps = m['parts'] as List;
      expect(ps, isNotEmpty, reason: '${m['id']}');
      for (final p in ps) {
        final pm = p as Map<String, dynamic>;
        expect(pm['file'], startsWith('audio/qisas/'));
        expect(pm['file'], endsWith('.mp3'));
        expect((pm['duration_sec'] as num) > 0, isTrue, reason: '${pm['file']}');
        parts++;
      }
    }
    expect(parts, 116);
  });

  test('الفهرس اللي على الموقع بيتبني بنفس الشكل', () {
    final f = File('assets/data/qisas.json');
    expect(f.existsSync(), isTrue);
    final data = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    // نفس الملف اللي بينشر على الموقع: لازم يفضل JSON صالح بحجم معقول.
    expect(jsonEncode(data).length, lessThan(400000));
  });

  test('QisasRepo بيقرا المضمّن ويبني روابط الصوت الصح', () async {
    final stories = await QisasRepo.i.load();
    expect(stories.length, 16);
    final first = stories.first;
    expect(first.title, contains('آدم'));
    expect(first.parts.first.url,
        'https://youssefjooaz09-byte.github.io/amal-liakhirtak/audio/qisas/adam/01.mp3');
    expect(first.seconds, greaterThan(0));
  });

  test('المدد في الفهرس مطابقة لملفات الموقع (عدد المقاطع لكل قصة)', () {
    final raw = jsonDecode(File('assets/data/qisas.json').readAsStringSync())
        as Map<String, dynamic>;
    final byId = <String, int>{
      for (final s in raw['stories'] as List)
        (s as Map<String, dynamic>)['id'] as String: (s['parts'] as List).length,
    };
    // القصص الكبيرة زي ما هي على الموقع.
    expect(byId['ibrahim'], 39);
    expect(byId['yusuf'], 32);
    expect(byId['adam'], 5);
  });
}
