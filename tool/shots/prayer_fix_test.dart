// لقطات إثبات إصلاح تنبيهات الصلاة (1.16.25): كارت حالة التنبيهات
// وصف «قبل الصلاة» في شاشة أذان كل صلاة.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/core/reminders.dart';
import 'package:basair/features/quran/mushaf_page.dart' show MushafData;
import 'package:basair/widgets/adhan_limits.dart';
import 'package:basair/features/worship/muezzin_screen.dart'
    show MuezzinPrayersSection;
import 'package:basair/theme/app_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory(_pub)
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons =
      FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
                  .readAsBytesSync(),
            ),
          ),
        );
  await icons.load();
  final mi = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
  await mi.load();
  for (final e in <String, List<String>>{
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'UthmanicHafs': ['assets/fonts/UthmanicHafs.otf'],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
  }.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      l.addFont(rootBundle.load(p));
    }
    await l.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await MushafData.i.load();
    SharedPreferences.setMockInitialValues({
      'pray_seeded': true,
      'pray_fajr': false, // عشان يبان «متوقف — أذان الصلاة مقفول»
      'pray_dhuhr': true,
      'pray_asr': true,
      'pray_maghrib': true,
      'pray_isha': true,
      'pre_fajr': 10,
      'pre_dhuhr': 0, // عشان يبان «متوقف» العادي
      'pre_asr': 10,
      'pre_maghrib': 10,
      'pre_isha': 10,
    });
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    // حالة الجهاز في اللقطة: الإشعارات شغالة، المنبّهات الدقيقة شغالة،
    // مَآب مش مستثنى من توفير البطارية، وفيه ٢٣ تنبيه مسجّل فعلًا.
    Reminders.debugStatusOverride = () async =>
        (notif: true, exact: true, battery: false, pending: 23);
    final now = DateTime.now();
    final dhuhr = DateTime(now.year, now.month, now.day, 11, 48);
    Reminders.i.scheduled
      ..clear()
      ..[4000] = (
        at: dhuhr.subtract(const Duration(minutes: 10)),
        title: 'بعد ١٠ دقايق: صلاة الظهر',
      )
      ..[1001] = (at: dhuhr, title: 'الظهر');
    Reminders.i.lastScheduledAt = DateTime(
      now.year,
      now.month,
      now.day,
      11,
      20,
    );
    await _loadFonts();
  });

  for (final dark in <bool>[false, true]) {
    testWidgets('limits ${dark ? 'dark' : 'light'}', (t) async {
      t.view.physicalSize = const Size(1080, 1700);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final state = await AppState.load();
      await t.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            builder: (context, child) =>
                Directionality(textDirection: TextDirection.rtl, child: child!),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: AdhanLimits(state: state),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('prayer_fix/limits_${dark ? 'dark' : 'light'}.png'),
      );
    });
  }

  testWidgets('muezzin prayers light', (t) async {
    t.view.physicalSize = const Size(1080, 2600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const Scaffold(body: SingleChildScrollView(child: MuezzinPrayersSection())),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('prayer_fix/muezzin_prayers.png'),
    );
  });

  testWidgets('seeding fresh install', (t) async {
    // تثبيت جديد: مفيش pray_seeded، فالتنبيهات الخمسة بتتفتح لوحدها و١٠ دقايق قبلها.
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    final on = [for (final p in kPrayers) state.prayerOn(p.key)];
    final pre = [for (final p in kPrayers) state.preMinutes(p.key)];
    expect(on, everyElement(isTrue));
    expect(pre, everyElement(equals(AppState.kDefaultPreMinutes)));
    // ومايتكتبش فوق اختيار موجود: نفس التفضيلات بعد إعادة التحميل.
    await state.setPreMinutes('fajr', 20);
    final again = await AppState.load();
    expect(again.preMinutes('fajr'), 20);
    expect(again.preMinutes('dhuhr'), AppState.kDefaultPreMinutes);
    Reminders.i.scheduleFailures = 0;
  });
}
