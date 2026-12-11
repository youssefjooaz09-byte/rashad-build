import 'package:flutter_test/flutter_test.dart';

import 'package:basair/data/fatwa_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled fatwa bank is large and every card carries a source', () async {
    await FatwaRepo.i.load();
    expect(FatwaRepo.i.count, greaterThan(10000));
    for (var i = 0; i < FatwaRepo.i.count; i++) {
      final f = FatwaRepo.i.at(i);
      expect(f.q.trim(), isNotEmpty, reason: 'empty question at $i');
      expect(f.a.trim(), isNotEmpty, reason: 'empty answer at $i');
      expect(f.s.trim(), isNotEmpty, reason: 'missing source at $i');
    }
  });

  test('categories and search work over the bank', () async {
    await FatwaRepo.i.load();
    expect(FatwaRepo.i.categories, isNotEmpty);
    final pool = FatwaRepo.i.pool(FatwaRepo.i.categories.first);
    expect(pool, isNotEmpty);
    final hits = FatwaRepo.i.search('الصلاة');
    expect(hits, isNotEmpty);
  });
}
