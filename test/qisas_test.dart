import 'package:basair/core/audio_tag.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled stories load with their parts and text', () async {
    QisasRepo.allowRemote = false; // الاختبار على المضمّن، من غير نت
    final stories = await QisasRepo.i.load();
    // الفهرس اتحدّث من بيانات الموقع: ١٦ قصة / ١١٦ مقطع.
    expect(stories.length, 16);
    expect(stories.map((s) => s.parts.length).reduce((a, b) => a + b), 116);
    for (final s in stories) {
      for (final p in s.parts) {
        expect(p.url, startsWith('https://youssefjooaz09-byte.github.io/amal-liakhirtak/audio/qisas/'));
        expect(p.url, endsWith('.mp3'));
        // أجزاء إبراهيم ٢٤–٣٩ صوت من غير نص مكتوب، فالمسموح نص فاضي
        // بس مش مسموح نص فيه مسافات أو نص ناقص.
        expect(p.text, p.text.trim());
      }
    }
  });

  test('asset sources carry a MediaItem tag (just_audio_background requirement)', () {
    final src = taggedAsset('assets/audio/qisas/adam/01.mp3', 'الجزء ١');
    expect(src, isA<IndexedAudioSource>());
    final tag = (src as IndexedAudioSource).tag;
    expect(tag, isA<MediaItem>());
    expect((tag as MediaItem).title, 'الجزء ١');
    expect(tag.id, 'assets/audio/qisas/adam/01.mp3');
  });

  test('every story part builds a tagged source without throwing', () async {
    final stories = await QisasRepo.i.load();
    for (final s in stories) {
      for (final p in s.parts) {
        final src = taggedUri(p.url, '${s.title} — الجزء ${p.index}');
        expect((src as IndexedAudioSource).tag, isA<MediaItem>());
      }
    }
  });
}
