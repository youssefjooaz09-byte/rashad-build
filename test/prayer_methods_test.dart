import 'package:basair/data/prayer_times.dart';
import 'package:flutter_test/flutter_test.dart';

/// قيم مرجعية من api.aladhan.com (نفس مصدر الموقع) بتاريخ الجلب، بتوقيت المدينة المحلي.
typedef _Case = (String, double, double, String, CalcMethod, Madhab, DateTime, List<String>);

final List<_Case> _cases = [
  ('cairo', 30.0444, 31.2357, 'Africa/Cairo', CalcMethod.egyptian, Madhab.shafii, DateTime(2026, 12, 5), ['05:04', '06:36', '11:46', '14:36', '16:55', '18:17']),
  ('makkah', 21.4225, 39.8262, 'Asia/Riyadh', CalcMethod.ummAlQura, Madhab.shafii, DateTime(2026, 12, 5), ['05:23', '06:44', '12:11', '15:17', '17:38', '19:08']),
  ('london_dst', 51.5074, -0.1278, 'Europe/London', CalcMethod.mwl, Madhab.shafii, DateTime(2026, 7, 15), ['02:40', '05:01', '13:07', '17:25', '21:12', '23:25']),
  ('nyc_dst', 40.7128, -74.006, 'America/New_York', CalcMethod.isna, Madhab.shafii, DateTime(2026, 7, 15), ['04:03', '05:38', '13:02', '17:01', '20:26', '22:01']),
  ('karachi', 24.8607, 67.0011, 'Asia/Karachi', CalcMethod.karachi, Madhab.shafii, DateTime(2026, 12, 5), ['05:41', '07:02', '12:23', '15:23', '17:43', '19:03']),
  ('istanbul', 41.0082, 28.9784, 'Europe/Istanbul', CalcMethod.turkey, Madhab.shafii, DateTime(2026, 12, 5), ['06:35', '08:06', '13:00', '15:22', '17:43', '19:09']),
  ('cairo_hanafi', 30.0444, 31.2357, 'Africa/Cairo', CalcMethod.egyptian, Madhab.hanafi, DateTime(2026, 12, 5), ['05:04', '06:36', '11:46', '15:18', '16:55', '18:17']),
  ('dubai', 25.2048, 55.2708, 'Asia/Dubai', CalcMethod.dubai, Madhab.shafii, DateTime(2026, 12, 5), ['05:28', '06:50', '12:12', '15:09', '17:32', '18:51']),
  ('kuwait', 29.3759, 47.9774, 'Asia/Kuwait', CalcMethod.kuwait, Madhab.shafii, DateTime(2026, 12, 5), ['05:04', '06:28', '11:39', '14:31', '16:49', '18:11']),
  ('qatar', 25.2854, 51.531, 'Asia/Qatar', CalcMethod.qatar, Madhab.shafii, DateTime(2026, 12, 5), ['04:44', '06:05', '11:24', '14:24', '16:44', '18:14']),
  ('singapore', 1.3521, 103.8198, 'Asia/Singapore', CalcMethod.singapore, Madhab.shafii, DateTime(2026, 12, 5), ['05:31', '06:54', '12:55', '16:20', '18:57', '20:11']),
  ('auckland', -36.8485, 174.7633, 'Pacific/Auckland', CalcMethod.mwl, Madhab.shafii, DateTime(2026, 12, 5), ['04:05', '05:55', '13:11', '17:02', '20:28', '22:10']),
];

void main() {
  for (final c in _cases) {
    test('${c.$1}: ${c.$5.name} ${c.$6.name} يطابق AlAdhan خلال دقيقتين', () {
      final city = City(c.$1, '', c.$2, c.$3, tz: c.$4);
      final t = PrayerTimes.forDate(c.$7, city, method: c.$5, madhab: c.$6);
      final got = [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha];
      const names = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
      for (var i = 0; i < 6; i++) {
        final p = c.$8[i].split(':');
        final exp = int.parse(p[0]) * 60 + int.parse(p[1]);
        var diff = (got[i].hour * 60 + got[i].minute) - exp;
        if (diff > 720) diff -= 1440;
        if (diff < -720) diff += 1440;
        expect(diff.abs() <= 2, isTrue, reason: '${names[i]} expected ${c.$8[i]} got ${got[i].hour}:${got[i].minute} (diff $diff)');
      }
    });
  }
}
