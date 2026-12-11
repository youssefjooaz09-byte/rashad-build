import 'package:basair/core/reminders.dart';
import 'package:basair/data/muezzin_catalog.dart';
import 'package:basair/data/prayer_times.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('remote catalog rejects entries without licence, source or https', () {
    final list = MuezzinCatalog.parse('''{"muezzins":[
      {"id":"a","name":"ok","url":"https://x/a.mp3","license":"CC0","credit":"c","page":"https://p"},
      {"id":"b","name":"no licence","url":"https://x/b.mp3","credit":"c","page":"https://p"},
      {"id":"c","name":"http","url":"http://x/c.mp3","license":"CC0","credit":"c","page":"https://p"},
      {"id":"d","name":"no page","url":"https://x/d.mp3","license":"CC0","credit":"c"}]}''');
    expect(list.map((e) => e.id), ['r:a']);
  });

  test('المكتبة تعرض السبعة المضمّنين والتحميل البعيد متوقف (أوفلاين)', () async {
    expect(MuezzinCatalog.remoteEnabled, isFalse);
    final bundled = MuezzinCatalog.i.bundled;
    expect(bundled, hasLength(7));
    expect(bundled.map((e) => e.id), ['adhan_1', 'adhan_2', 'adhan_3', 'adhan_4', 'adhan_5', 'adhan_6', 'adhan_7']);
    expect(bundled.every((e) => e.isBundled && e.url.startsWith('android.resource://')), isTrue);
    await MuezzinCatalog.i.load();
    expect(MuezzinCatalog.i.loaded, isTrue);
    expect(MuezzinCatalog.i.remote, isEmpty);
    expect(MuezzinCatalog.i.failed, isFalse);
    expect(MuezzinCatalog.i.all, hasLength(7));
  });

  const cairo = City('القاهرة', 'مصر', 30.0444, 31.2357, tz: 'Africa/Cairo');
  test('pre-prayer slots sit the chosen minutes before each prayer, with ids apart from the adhan', () {
    final from = DateTime(2026, 6, 1, 0, 0);
    final pre = earlySlots(city: cairo, from: from, key: 'fajr', minutes: 20, idBase: kPreIdBase);
    final adhan = prayerSlots(city: cairo, from: from, enabled: {'fajr'});
    expect(pre.length, adhan.length);
    for (var i = 0; i < pre.length; i++) {
      expect(adhan[i].at.difference(pre[i].at).inMinutes, 20);
      expect(pre[i].id, isNot(adhan[i].id));
    }
    expect(earlySlots(city: cairo, from: from, key: 'fajr', minutes: 0, idBase: kPreIdBase), isEmpty);
  });

  test('wake alarm ids never collide with prayer, salawat, khatm or pre-prayer ids', () {
    final from = DateTime(2026, 6, 1);
    final wake = earlySlots(city: cairo, from: from, key: 'fajr', minutes: 30, idBase: kWakeIdBase).map((s) => s.id).toSet();
    final pre = earlySlots(city: cairo, from: from, key: 'isha', minutes: 10, idBase: kPreIdBase).map((s) => s.id).toSet();
    final adhan = prayerSlots(city: cairo, from: from, enabled: {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'}).map((s) => s.id).toSet();
    expect(wake.intersection(pre), isEmpty);
    expect(wake.intersection(adhan), isEmpty);
    expect(wake.every((i) => i >= kWakeIdBase && i < kWakeIdBase + 500), isTrue);
    expect(pre.every((i) => i >= kPreIdBase && i < kKhatmIdBase + 5000 && i < kWakeIdBase), isTrue);
  });
}
