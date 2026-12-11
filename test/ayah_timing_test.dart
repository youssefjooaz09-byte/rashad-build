import 'package:basair/data/ayah_timing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  realFatihaTest();
  test('parses timings and drops the basmala row', () {
    final list = AyahTiming.parse([
      {'ayah': 0, 'start_time': 0, 'end_time': 300},
      {'ayah': 1, 'start_time': 300, 'end_time': 3240},
      {'ayah': 2, 'start_time': 3240, 'end_time': 9100},
    ]);
    expect(list.length, 2);
    expect(list.first.ayah, 1);
    expect(list.last.endMs, 9100);
  });

  test('ignores malformed rows', () {
    final list = AyahTiming.parse([
      {'ayah': 1, 'start_time': 0, 'end_time': 0},
      {'ayah': 'x', 'start_time': 0, 'end_time': 10},
      {'ayah': 2, 'start_time': 10, 'end_time': 20},
    ]);
    expect(list.length, 1);
    expect(list.single.ayah, 2);
  });

  test('picks the ayah playing at a position', () {
    final list = AyahTiming.parse([
      {'ayah': 1, 'start_time': 300, 'end_time': 3240},
      {'ayah': 2, 'start_time': 3240, 'end_time': 9100},
      {'ayah': 3, 'start_time': 9100, 'end_time': 12000},
    ]);
    expect(AyahTiming.at(list, const Duration(milliseconds: 100)), isNull);
    expect(AyahTiming.at(list, const Duration(milliseconds: 500))?.ayah, 1);
    expect(AyahTiming.at(list, const Duration(milliseconds: 3240))?.ayah, 2);
    expect(AyahTiming.at(list, const Duration(milliseconds: 11000))?.ayah, 3);
    expect(AyahTiming.at(list, const Duration(seconds: 30))?.ayah, 3);
  });

  test('coverage: only mapped reciters have timing', () {
    expect(AyahTimingRepo.readIds.length, 42);
    expect(AyahTimingRepo.i.hasTiming('yasser-dosari'), isTrue);
    expect(AyahTimingRepo.i.hasTiming('maher-muaiqly'), isFalse);
    // الأحد عشر اللي اتأكدنا إن ترقيم الآيات عندهم زي نصنا بالظبط.
    for (final k in const [
      'ibrahim-akhdar',
      'akram-alaqmi',
      'muhammad-shah',
      'zain-ahmad',
      'jamaan-osaimi',
      'wadee-yamani-r1',
      'khalid-mohanna-r1',
      'tawfeeq-sayegh-r1',
      'ahmad-tarabulsi-r2',
      'khalid-qahtani-r1',
      'ahmad-amer-r1',
    ]) {
      expect(AyahTimingRepo.readIds.containsKey(k), isTrue, reason: k);
    }
    // أي شيخ بقراءة غير حفص مش بيتحط هنا خالص.
    for (final k in const ['m-mahmoud-husary-r3', 'm-omar-kazabri-r1']) {
      expect(AyahTimingRepo.readIds.containsKey(k), isFalse, reason: k);
    }
    // دول عندهم توقيت منشور بس بترقيم آيات مختلف عن حفص، فمش بنظلل بيه.
    for (final k in const [
      'dokali-alim-r1',
      'yassen-jazairi-r1',
      'laayoun-kouchi-r1',
    ]) {
      expect(AyahTimingRepo.readIds.containsKey(k), isFalse, reason: k);
    }
  });
}

void realFatihaTest() {
  // توقيتات حقيقية من mp3quran (ياسر الدوسري، الفاتحة): الآية تتغير مع الموضع.
  test('real Fatiha timings: ayah changes with position', () {
    final t = AyahTiming.parse([
      for (final r in const [
        [1, 300, 3240], [2, 3240, 9280], [3, 9280, 15800], [4, 15800, 22160],
        [5, 22160, 29180], [6, 29180, 32140], [7, 32140, 46340],
      ])
        {'ayah': r[0], 'start_time': r[1], 'end_time': r[2]},
    ]);
    int? at(int ms) => AyahTiming.at(t, Duration(milliseconds: ms))?.ayah;
    expect(at(100), isNull);
    expect(at(1000), 1);
    expect(at(3239), 1);
    expect(at(3240), 2);
    expect(at(12000), 3);
    expect(at(30000), 6);
    expect(at(45000), 7);
  });
}
