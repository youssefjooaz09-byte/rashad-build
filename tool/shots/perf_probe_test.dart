// قياس زمن تحليل ملفات البيانات الكبيرة (١.٥ ميجا لكل ملف) على الـisolate
// الرئيسي، عشان الرقم في التقرير يبقى مقيس مش تقديري.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('قياس تحليل ملفات القرآن', () {
    for (final path in [
      'assets/quran/quran_ar.json',
      'assets/quran/pages.json',
      'assets/data/egypt_reciters.json',
    ]) {
      final raw = File(path).readAsStringSync();
      final sw = Stopwatch()..start();
      jsonDecode(raw);
      sw.stop();
      // ignore: avoid_print
      print('PARSE $path bytes=${raw.length} ms=${sw.elapsedMilliseconds}');
    }
  });
}
