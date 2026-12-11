import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/tajweed.dart';
import 'package:basair/features/quran/mushaf_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('per repo', () async {
    SharedPreferences.setMockInitialValues({});
    Future<void> t(String n, Future<void> Function() f) async {
      final sw = Stopwatch()..start();
      await f();
      // ignore: avoid_print
      print('R $n ${sw.elapsedMilliseconds}');
    }
    await t('daily', Daily.i.load);
    await t('adhkar', AdhkarRepo.i.load);
    await t('content', ContentRepo.i.load);
    await t('extra', ExtraRepo.i.load);
    await t('reciters', RecitersRepo.i.load);
    await t('mushaf', MushafData.i.load);
    await t('tajweed', Tajweed.i.load);
    await t('egypt', EgyptReciters.i.load);
  });
}
