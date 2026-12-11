import 'package:basair/data/khatm_progress.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await QuranRepo.i.load();
  });

  test('all thirty juz complete every surah', () {
    final all = {for (var j = 1; j <= 30; j++) j};
    expect(KhatmProgress.surahsDone(all), 114);
    expect(KhatmProgress.ayahsDone(all), QuranRepo.i.totalAyahs);
    expect(KhatmProgress.percent(all), 1.0);
  });

  test('nothing marked means no progress', () {
    expect(KhatmProgress.surahsDone(const {}), 0);
    expect(KhatmProgress.ayahsDone(const {}), 0);
    expect(KhatmProgress.percent(const {}), 0);
  });

  test('the first juz completes only the short surahs it covers', () {
    final done = KhatmProgress.surahsDone(const {1});
    expect(done, greaterThan(0));
    expect(done, lessThan(114));
    // الفاتحة كاملة داخل الجزء الأول
    expect(KhatmProgress.juzOfSurah(1), {1});
  });

  test('juz labels come from the mushaf data', () {
    expect(KhatmProgress.startOf(1)!.surah, 1);
    expect(QuranRepo.normalize(KhatmProgress.label(1)), contains(QuranRepo.normalize('الفاتحة')));
    expect(KhatmProgress.label(30), isNotEmpty);
  });
}
