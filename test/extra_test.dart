import 'package:basair/data/extra_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/site_daily.dart';

/// The extra sections ship as plain JSON converted from the site's own data
/// files. These tests make sure the bundle carries real content, not empty
/// lists that would render as a blank screen on the phone.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ExtraRepo.i.load();
    await SiteDaily.i.load();
  });

  test('سير العلماء are bundled with their source text', () {
    final s = ExtraRepo.i.scholars;
    expect(s, isNotEmpty);
    for (final scholar in s) {
      expect(scholar.name.trim(), isNotEmpty);
      expect(scholar.excerpt, isNotEmpty, reason: 'no text for ${scholar.name}');
      expect(scholar.url, startsWith('https://'));
    }
  });

  test('دروس الشيوخ are bundled with playable video ids', () {
    final l = ExtraRepo.i.lessons;
    expect(l.length, greaterThan(500));
    expect(l.every((e) => e.id.length >= 6 && e.url.contains('youtube.com/watch')), isTrue);
    expect(ExtraRepo.i.lessonAuthors.length, greaterThan(1));
  });

  test('معرض صور المساجد has https image links', () {
    final m = ExtraRepo.i.mosques;
    expect(m.length, greaterThan(20));
    expect(m.every((p) => p.thumb.startsWith('https://') && p.full.startsWith('https://')), isTrue);
  });
}
