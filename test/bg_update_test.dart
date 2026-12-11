import 'package:basair/core/bg_update.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('background update check respects quiet hours', () {
    test('outside quiet hours it runs now', () {
      expect(BgUpdate.minutesUntilQuietEnds(DateTime(2026, 12, 5, 14), true, '22:30', '05:30'), isNull);
    });
    test('quiet switched off never delays', () {
      expect(BgUpdate.minutesUntilQuietEnds(DateTime(2026, 12, 5, 23), false, '22:30', '05:30'), isNull);
    });
    test('late evening waits until the morning end of the window', () {
      // 23:00 -> 05:30 is 6h30 = 390 minutes, plus one.
      expect(BgUpdate.minutesUntilQuietEnds(DateTime(2026, 12, 5, 23), true, '22:30', '05:30'), 391);
    });
    test('after midnight waits the remainder', () {
      // 04:00 -> 05:30 is 90 minutes, plus one.
      expect(BgUpdate.minutesUntilQuietEnds(DateTime(2026, 12, 6, 4), true, '22:30', '05:30'), 91);
    });
  });
}
