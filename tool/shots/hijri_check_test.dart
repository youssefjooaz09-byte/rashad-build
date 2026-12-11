import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/hijri.dart';

void main() {
  test('hijri conversion', () {
    for (final d in [
      DateTime(2026, 12, 10),
      DateTime(2026, 11, 12),
      DateTime(2026, 6, 16),
      DateTime(2025, 3, 1),
    ]) {
      final h = HijriDate.fromGregorian(d);
      // ignore: avoid_print
      print('${d.year}-${d.month}-${d.day} => ${h.year}-${h.month}-${h.day} (${h.monthName})');
    }
  });
}
