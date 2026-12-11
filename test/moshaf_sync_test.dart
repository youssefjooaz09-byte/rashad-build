import 'dart:async';

import 'package:basair/features/quran/moshaf_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts without timing for an unmapped reciter', () async {
    final sync = MoshafSync(reciterKey: 'unknown-sheikh', surah: 1);
    await sync.attach(const Stream<Duration>.empty());
    expect(sync.loaded, isTrue);
    expect(sync.hasTiming, isFalse);
    expect(sync.currentAyah, isNull);
    sync.dispose();
  });

  test('jumpTo is a no-op when there is no timing', () {
    final sync = MoshafSync(reciterKey: 'unknown-sheikh', surah: 1);
    sync.jumpTo(const Duration(seconds: 5));
    expect(sync.currentAyah, isNull);
    sync.dispose();
  });
}
