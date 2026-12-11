import 'package:flutter_test/flutter_test.dart';

import 'package:basair/core/reminders.dart';

void main() {
  group('quiet hours', () {
    test('a window that runs past midnight wraps around', () {
      expect(inQuietWindow(DateTime(2026, 1, 1, 23, 0), '22:30', '05:30'), isTrue);
      expect(inQuietWindow(DateTime(2026, 1, 1, 2, 0), '22:30', '05:30'), isTrue);
      expect(inQuietWindow(DateTime(2026, 1, 1, 12, 0), '22:30', '05:30'), isFalse);
      expect(inQuietWindow(DateTime(2026, 1, 1, 6, 0), '22:30', '05:30'), isFalse);
    });

    test('a same-day window is a plain range', () {
      expect(inQuietWindow(DateTime(2026, 1, 1, 13, 0), '12:00', '15:00'), isTrue);
      expect(inQuietWindow(DateTime(2026, 1, 1, 11, 59), '12:00', '15:00'), isFalse);
      expect(inQuietWindow(DateTime(2026, 1, 1, 15, 0), '12:00', '15:00'), isFalse);
    });

    test('the start minute counts and an empty window mutes nothing', () {
      expect(inQuietWindow(DateTime(2026, 1, 1, 22, 30), '22:30', '05:30'), isTrue);
      expect(inQuietWindow(DateTime(2026, 1, 1, 3, 0), '03:00', '03:00'), isFalse);
    });

    test('clock strings parse to minutes of the day', () {
      expect(clockMinutes('00:00'), 0);
      expect(clockMinutes('05:30'), 330);
      expect(clockMinutes('22:45'), 1365);
      expect(clockMinutes('bad'), 0);
    });
  });
}
