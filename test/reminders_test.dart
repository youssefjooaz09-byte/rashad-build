import 'dart:io';

import 'package:basair/core/reminders.dart';
import 'package:basair/data/prayer_times.dart';
import 'package:flutter_test/flutter_test.dart';

/// The five prayers and the salawat reminder are plain scheduled alarms, so the
/// only thing worth testing is the schedule they produce: which instants, in
/// which order, with which ids. Everything here is timezone independent: the
/// times are compared as instants (UTC), not as wall-clock strings.
void main() {
  const cairo = City('القاهرة', 'مصر', 30.0444, 31.2357);

  /// True when [actual] is within [tolerance] of [expected].
  void expectInstant(DateTime actual, DateTime expected, {Duration tolerance = const Duration(minutes: 2)}) {
    expect(
      actual.toUtc().difference(expected.toUtc()).abs() <= tolerance,
      isTrue,
      reason: 'expected ~${expected.toUtc()} got ${actual.toUtc()}',
    );
  }

  group('prayer times', () {
    test('match AlAdhan (Egyptian method) for Cairo in December', () {
      // api.aladhan.com/v1/timings/05-12-2026?method=5 (Cairo, UTC+2):
      // 05:04 / 06:36 / 11:46 / 14:36 / 16:55 / 18:17 local.
      final t = PrayerTimes.forDate(DateTime(2026, 12, 5), cairo);
      expectInstant(t.fajr, DateTime.utc(2026, 12, 5, 3, 4));
      expectInstant(t.sunrise, DateTime.utc(2026, 12, 5, 4, 36));
      expectInstant(t.dhuhr, DateTime.utc(2026, 12, 5, 9, 46));
      expectInstant(t.asr, DateTime.utc(2026, 12, 5, 12, 36));
      expectInstant(t.maghrib, DateTime.utc(2026, 12, 5, 14, 55));
      expectInstant(t.isha, DateTime.utc(2026, 12, 5, 16, 17));
    });

    test('follow the clock change on the Egyptian DST switch day', () {
      // api.aladhan.com/v1/timings/24-04-2026?method=5 (Cairo, UTC+3 after the
      // 00:00 change): 04:46 / 06:19 / 12:53 / 16:29 / 19:28 / 20:51 local.
      // A schedule that used the midnight offset would be an hour late here.
      final t = PrayerTimes.forDate(DateTime(2026, 4, 24), cairo);
      expectInstant(t.fajr, DateTime.utc(2026, 4, 24, 1, 46));
      expectInstant(t.dhuhr, DateTime.utc(2026, 4, 24, 9, 53));
      expectInstant(t.isha, DateTime.utc(2026, 4, 24, 17, 51));
    });

    test('are in order every day of the year', () {
      for (var month = 1; month <= 12; month++) {
        for (final day in const [1, 10, 20, 28]) {
          final t = PrayerTimes.forDate(DateTime(2026, month, day), cairo);
          expect(t.fajr.isBefore(t.sunrise), isTrue, reason: '$month/$day fajr<sunrise');
          expect(t.sunrise.isBefore(t.dhuhr), isTrue, reason: '$month/$day sunrise<dhuhr');
          expect(t.dhuhr.isBefore(t.asr), isTrue, reason: '$month/$day dhuhr<asr');
          expect(t.asr.isBefore(t.maghrib), isTrue, reason: '$month/$day asr<maghrib');
          expect(t.maghrib.isBefore(t.isha), isTrue, reason: '$month/$day maghrib<isha');
        }
      }
    });
  });

  group('prayer slots', () {
    final from = DateTime.utc(2026, 12, 5, 0, 0);

    test('only schedule the prayers that are switched on', () {
      final slots = prayerSlots(city: cairo, from: from, enabled: {'fajr'}, days: 7);
      expect(slots, isNotEmpty);
      expect(slots.every((s) => s.key == 'fajr'), isTrue);
      expect(slots.length, inInclusiveRange(6, 7));
    });

    test('cover the whole window, in order, with unique ids', () {
      final slots = prayerSlots(
        city: cairo,
        from: from,
        enabled: {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'},
        days: kPrayerDaysAhead,
      );
      expect(slots.length, inInclusiveRange(kPrayerDaysAhead * 5 - 5, kPrayerDaysAhead * 5));
      expect(slots.map((s) => s.id).toSet().length, slots.length);
      for (var i = 1; i < slots.length; i++) {
        expect(slots[i].at.isBefore(slots[i - 1].at), isFalse);
      }
      expect(slots.every((s) => s.at.isAfter(from)), isTrue);
    });

    test('nothing is scheduled when every prayer is off', () {
      expect(prayerSlots(city: cairo, from: from, enabled: const {}), isEmpty);
    });

    test('ids stay inside the prayer range', () {
      final slots = prayerSlots(city: cairo, from: from, enabled: {'isha'}, days: 3);
      for (final s in slots) {
        expect(s.id, greaterThanOrEqualTo(kPrayerIdBase));
        expect(s.id, lessThan(kSalawatIdBase));
      }
    });
  });

  group('salawat slots', () {
    test('step by the chosen interval, starting after now', () {
      final from = DateTime(2026, 12, 5, 10, 7);
      final slots = salawatSlots(from: from, minutes: 30, count: 5);
      expect(slots.length, 5);
      expect(slots.first.difference(from).inMinutes, 30);
      for (var i = 1; i < slots.length; i++) {
        expect(slots[i].difference(slots[i - 1]).inMinutes, 30);
      }
    });

    test('honour a custom interval', () {
      final slots = salawatSlots(from: DateTime(2026, 12, 5, 8), minutes: 90, count: 3);
      expect(slots[1].difference(slots[0]).inMinutes, 90);
      expect(slots[2].difference(slots[1]).inMinutes, 90);
    });

    test('clamp silly intervals instead of scheduling thousands of alarms', () {
      final fast = salawatSlots(from: DateTime(2026, 12, 5, 8), minutes: 1, count: 2);
      expect(fast[1].difference(fast[0]).inMinutes, kSalawatMinMinutes);
      final slow = salawatSlots(from: DateTime(2026, 12, 5, 8), minutes: 5000, count: 2);
      expect(slow[1].difference(slow[0]).inMinutes, kSalawatMaxMinutes);
    });

    test('a full batch stays under the Android alarm budget', () {
      expect(kSalawatMaxSlots + kPrayerDaysAhead * 5 + kReminders.length, lessThan(400));
    });
  });

  test('the prayer sound resource name matches the bundled file', () {
    // android/app/src/main/res/raw/prayer_reminder.mp3 — one place to swap it.
    expect(kPrayerSound, 'prayer_reminder');
    final sound = File('android/app/src/main/res/raw/$kPrayerSound.mp3');
    expect(sound.existsSync(), isTrue, reason: 'missing ${sound.path}');
    expect(sound.lengthSync(), greaterThan(10000), reason: 'sound file looks empty');
    expect(kPrayerChannelId, isNot(kRemindersChannelId));
    expect(kPrayerChannelId, isNot(kSalawatChannelId));
  });

  test('the salawat sound is bundled', () {
    expect(kSalawatSound, 'salawat_reminder');
    final f = File('android/app/src/main/res/raw/$kSalawatSound.mp3');
    expect(f.existsSync(), isTrue);
    expect(f.lengthSync(), greaterThan(10000));
  });
}
