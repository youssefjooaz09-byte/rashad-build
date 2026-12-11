import 'package:flutter_test/flutter_test.dart';

import 'package:basair/data/radio_sources.dart';

void main() {
  test('روابط radiojar بتتحول لـhttps قبل التشغيل', () {
    expect(
      httpsEdgeUrl('http://n0e.radiojar.com/8s5u5tpdtwzuv?rj-tok=abc'),
      'https://n0e.radiojar.com/8s5u5tpdtwzuv?rj-tok=abc',
    );
    // https بيفضل زي ما هو
    expect(
      httpsEdgeUrl('https://stream.radiojar.com/8s5u5tpdtwzuv'),
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    );
    expect(httpsEdgeUrl('not a url'), 'not a url');
  });

  test('مصادر الإذاعة كلها https وفيها مصدر احتياطي', () {
    expect(kRadioSources.length, greaterThanOrEqualTo(2));
    for (final s in kRadioSources) {
      expect(s.url.startsWith('https://'), isTrue, reason: s.url);
      expect(s.label.isNotEmpty, isTrue);
    }
    // الأساسي بث HLS من الموقع الرسمي.
    expect(kRadioSources.first.hls, isTrue);
    expect(kRadioSources.first.url.contains('.m3u8'), isTrue);
  });
}
