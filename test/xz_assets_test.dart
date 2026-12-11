import 'package:basair/data/content.dart';
import 'package:basair/data/fatwa_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // فكّ الأصول المضغوطة بطيء (الفتاوى لوحدها ~7 ثواني)، فنرفع سقف الاختبار
  // بدل ما يفشل بالتايم أوت على ماكينة CI بطيئة.
  const slow = Timeout(Duration(minutes: 3));
  TestWidgetsFlutterBinding.ensureInitialized();
  test('الأصول المضغوطة بـ XZ تُفكّ وتعمل: الفتاوى والتفسير والحديث', () async {
    final sw = Stopwatch()..start();
    await FatwaRepo.i.load();
    expect(FatwaRepo.i.count, greaterThan(1000));
    // ignore: avoid_print
    print('fatwa decode+parse ${sw.elapsedMilliseconds}ms (${FatwaRepo.i.count})');
    await ContentRepo.i.load();
    expect(ContentRepo.i.books, isNotEmpty);
    final b = ContentRepo.i.books.first;
    final rows = await ContentRepo.i.chapter(b, b.chapters.first);
    expect(rows, isNotEmpty);
  }, timeout: slow);
}
