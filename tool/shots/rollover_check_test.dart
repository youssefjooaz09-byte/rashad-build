import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/data/prayer_times.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/theme/app_theme.dart';

void main() {
  testWidgets('next prayer advances when its time passes', (t) async {
    SharedPreferences.setMockInitialValues({});
    tzdata.initializeTimeZones();
    final city = const City('القاهرة', 'مصر', 30.0444, 31.2357, tz: 'Africa/Cairo');
    final base = DateTime(2026, 12, 10, 12, 0);
    final times = PrayerTimes.forDate(base, city);
    final maghrib = times.maghrib;

    appNow = () => maghrib.subtract(const Duration(minutes: 1));
    final state = await AppState.load();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (c, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: const PrayerScreen(),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    final before = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').toList();
    // ignore: avoid_print
    print('BEFORE_HAS_MAGHRIB ${before.where((x) => x.contains('المغرب')).length}');

    appNow = () => maghrib.add(const Duration(minutes: 1));
    await t.pump(const Duration(seconds: 2));
    final after = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').toList();
    // ignore: avoid_print
    print('AFTER_NEXT_ISHA ${after.where((x) => x.contains('العشاء')).length}');
    // ignore: avoid_print
    print('AFTER_STILL_MAGHRIB_NEXT ${after.where((x) => x.contains('بعد')).length}');
    appNow = DateTime.now;
  });
}
