import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/data/library_store.dart';
import 'package:basair/features/quran/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('playlists and download metadata persist', () async {
    SharedPreferences.setMockInitialValues({});
    final s = LibraryStore.i;
    await s.load();
    const a = AudioItem(id: 'u1', title: 'سورة الفاتحة', subtitle: 'قارئ', url: 'https://x/001.mp3');
    await s.createPlaylist('المفضلة');
    await s.addToPlaylist('المفضلة', a);
    await s.addToPlaylist('المفضلة', a);
    expect(s.playlists['المفضلة']!.length, 1);
    await s.rememberDownload(a);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('playlists'), contains('سورة الفاتحة'));
    expect(p.getString('dlMeta'), contains('u1'));
    await s.forgetDownload('u1');
    await s.removeFromPlaylist('المفضلة', 'u1');
    expect(s.downloads, isEmpty);
    expect(s.playlists['المفضلة'], isEmpty);
  });

  test('sleep timer sets and clears', () {
    final c = AudioController.i;
    c.setSleep(const Duration(minutes: 10));
    expect(c.sleepAt, isNotNull);
    c.setSleep(null);
    expect(c.sleepAt, isNull);
  });
}
