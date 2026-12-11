// قياس مسار الإقلاع الحقيقي (نفس ترتيب lib/main.dart) عشان رقم «البدء البارد»
// في التقرير يبقى مقيس مش تقديري. كل مرحلة لوحدها + الإجمالي.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/tajweed.dart';
import 'package:basair/features/quran/mushaf_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('مسار الإقلاع', () async {
    SharedPreferences.setMockInitialValues({});
    final total = Stopwatch()..start();
    final t = <String, int>{};

    var sw = Stopwatch()..start();
    await AppState.load();
    t['state'] = sw.elapsedMilliseconds;

    // نفس ترتيب lib/main.dart دلوقتي: المحتوى والمصحف مش في طريق أول إطار.
    sw = Stopwatch()..start();
    await Future.wait([
      QuranRepo.i.load(),
      Tajweed.i.load(),
      Daily.i.load(),
      AdhkarRepo.i.load(),
      ExtraRepo.i.load(),
      RecitersRepo.i.load(),
    ]);
    t['awaited'] = sw.elapsedMilliseconds;
    total.stop();

    // ignore: avoid_print
    print('BOOT total_ms=${total.elapsedMilliseconds} '
        'state=${t['state']} awaited=${t['awaited']}');
  });
}
