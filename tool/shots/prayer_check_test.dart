import 'package:flutter_test/flutter_test.dart';
import 'package:basair/data/prayer_times.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  test('print beni suef times', () async {
    tzdata.initializeTimeZones();
    final city = City('بني سويف', 'مصر', 29.0661, 31.0994, tz: 'Africa/Cairo');
    for (final off in [0, 1]) {
      final d = DateTime.now().add(Duration(days: off));
      final t = PrayerTimes.forDate(d, city);
      String f(DateTime x) => '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
      // ignore: avoid_print
      print('${d.year}-${d.month}-${d.day} fajr=${f(t.fajr)} sunrise=${f(t.sunrise)} dhuhr=${f(t.dhuhr)} asr=${f(t.asr)} maghrib=${f(t.maghrib)} isha=${f(t.isha)}');
    }
    final now = DateTime.now();
    final n = PrayerTimes.forDate(now, city).next(now);
    // ignore: avoid_print
    print('next=${n.name} ${n.time}');
    // ignore: avoid_print
    print('local now=$now tz=${now.timeZoneName}');
  });
}
