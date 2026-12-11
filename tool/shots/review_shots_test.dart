// لقطات المراجعة اللي بتتبعت ليوسف: ٩ شاشات على ٣٩٠ نقطة عرض (1170×2532)
// مع مساحة شريط الحالة فوق، من نفس ثيم التطبيق.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/site_quran.dart';
import 'package:basair/shell.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/features/quran/mushaf_reader_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/theme/app_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _fonts() async {
  final symbols = Directory(_pub)
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  await (FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
        ..addFont(Future.value(ByteData.sublistView(
          File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
              .readAsBytesSync(),
        ))))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(File(
                '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
            .readAsBytesSync()))))
      .load();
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
  // ساعة ثابتة: الرئيسية والصلاة فيهم عدّاد حيّ، ومن غير التثبيت اللقطات
  // بتختلف من تشغيل لتشغيل.
  setUp(() => appNow = () => DateTime(2026, 12, 5, 21, 0));
  tearDown(() => appNow = DateTime.now);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await QuranRepo.i.load();
    await MushafData.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await AdhkarRepo.i.load();
    await RecitersRepo.i.load();
    await Daily.i.load();
    await SiteQuran.i.load();
    await EgyptReciters.i.load();
    await _fonts();
  });

  final shots = <(String, bool, Widget, bool)>[
    // الرئيسية بالشريط السفلي كامل زي ما المستخدم بيشوفها.
    ('review_home_light', false, const Shell(), false),
    ('review_home_dark', true, const Shell(), false),
    // آخر الصفحة الرئيسية: كارت «حديث اليوم» لازم يبان كامل فوق الشريط.
    ('review_home_dark_bottom', true, const Shell(), false),
    ('review_prayer_light', false, const PrayerScreen(), false),
    ('review_quran_index_light', false, const QuranScreen(), false),
    ('review_quran_resume_light', false, const QuranScreen(), true),
    ('review_mushaf_light', false, const MushafReaderScreen(initialPage: 3), false),
    ('review_mushaf_dark', true, const MushafReaderScreen(initialPage: 3), false),
    ('review_reciters_light', false, const RecitersScreen(), false),
    ('review_all_sections_light', false, const AllSectionsScreen(), false),
    ('review_adhkar_light', false, const AdhkarScreen(), false),
    ('review_settings_light', false, const SettingsScreen(), false),
  ];

  for (final (name, dark, screen, seeded) in shots) {
    testWidgets(name, (t) async {
      // ٣٩٠ نقطة عرض × ٨٤٤ نقطة طول، ومساحة ٤٤ نقطة فوق لشريط الحالة.
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      final state = await AppState.load();
      if (seeded) {
        // موضع قراءة سابق + علامة يدوية، عشان الكروت تبان في اللقطة.
        await state.saveResume(page: 3, surah: 2, ayah: 6, surahName: 'البقرة');
        await state.setBookmark(440, 36, 12, surahName: 'يس');
      }
      await t.pumpWidget(AppScope(
        state: state,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            devicePixelRatio: 3,
            padding: EdgeInsets.only(top: 44, bottom: 34),
            viewPadding: EdgeInsets.only(top: 44, bottom: 34),
            textScaler: TextScaler.noScaling,
          ),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            builder: (context, child) =>
                Directionality(textDirection: TextDirection.rtl, child: child!),
            home: screen,
          ),
        ),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      if (name.endsWith('_bottom')) {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -1400));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('review/$name.png'),
      );
    });
  }
}
