import 'package:basair/data/content.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranRepo.i.load();
    await ContentRepo.i.load();
  });

  test('the bundled content loads', () {
    final repo = ContentRepo.i;
    expect(repo.books.length, 9);
    expect(repo.books.fold<int>(0, (a, b) => a + b.chapters.length), 385);
    expect(repo.books.fold<int>(0, (a, b) => a + b.n), greaterThan(30000));
    expect(repo.tafsir.length, 114);
    expect(repo.tafsirOf(1, 1), isNotNull);
    expect(repo.names.length, 99);
    expect(repo.prophets.length, greaterThan(20));
    expect(repo.library.length, greaterThan(100));
    expect(repo.library.every((b) => b.pdf.startsWith('https://')), isTrue);
    expect(repo.majalis.length, greaterThan(5));
    expect(repo.videos.length, greaterThan(500));
    expect(repo.quiz.length, greaterThan(20));
    expect(repo.stories.length, greaterThan(20));
    expect(repo.hekayat.length, greaterThan(10));
    expect(repo.munshids.length, greaterThan(5));
    expect(repo.photos.length, greaterThan(50));
    expect(repo.qisas.isNotEmpty, isTrue);
    expect(repo.topics.length, 2);
  });

  test('a hadith chapter loads from the compressed asset', () async {
    final book = ContentRepo.i.books.firstWhere((b) => b.id == 'bukhari');
    final chapter = book.chapters.first;
    final rows = await ContentRepo.i.chapter(book, chapter);
    expect(rows.length, chapter.n);
    expect(rows.first[0], isA<int>());
    expect(rows.first[1], isA<String>());
    expect((rows.first[1] as String).length, greaterThan(50));
  });

  test('majalis episode URLs are built like the site does', () {
    final series = ContentRepo.i.majalis.first;
    final url = series.url(series.ok.first);
    expect(url, startsWith('https://'));
    expect(url, endsWith('.mp3'));
  });

  test('hadith search streams over the whole corpus', () async {
    final hits = await ContentRepo.i.searchHadith('الصلاة', limit: 5);
    expect(hits, isNotEmpty);
    expect(QuranRepo.normalize(hits.first.text).contains(QuranRepo.normalize('الصلاة')), isTrue);
  });
}
