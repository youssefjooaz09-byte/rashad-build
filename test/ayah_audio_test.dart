import 'package:basair/data/ayah_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('everyayah filenames are SSSAAA, not a global index', () {
    expect(AyahAudio.fileName(surah: 1, ayah: 1), '001001.mp3');
    expect(AyahAudio.fileName(surah: 2, ayah: 255), '002255.mp3');
    expect(AyahAudio.fileName(surah: 114, ayah: 6), '114006.mp3');
    expect(
      AyahAudio.url(reciterKey: 'maher-muaiqly', surah: 1, ayah: 1),
      'https://everyayah.com/data/MaherAlMuaiqly128kbps/001001.mp3',
    );
    expect(AyahAudio.url(reciterKey: 'nope', surah: 1, ayah: 1), isNull);
  });

  test('the ayyub folder is spelled the way everyayah spells it', () {
    // الرابط الحقيقي فيه uuin: Muhammad_Ayyoub (اتأكدنا منه بطلب فعلي).
    expect(
      AyahAudio.url(reciterKey: 'm-muhammad-ayyub-r2', surah: 2, ayah: 255),
      'https://everyayah.com/data/Muhammad_Ayyoub_128kbps/002255.mp3',
    );
  });

  test('surahs everyayah does not have for a reciter are marked as gaps', () {
    expect(AyahAudio.missingSurah('mustafa-ismail', 36), isTrue);
    expect(AyahAudio.missingSurah('mustafa-ismail', 3), isTrue);
    expect(AyahAudio.missingSurah('mustafa-ismail', 2), isFalse);
    expect(AyahAudio.missingSurah('maher-muaiqly', 36), isFalse);
    expect(AyahAudio.missingSurah('nope', 36), isFalse);
  });
}
