import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/site_daily.dart';
import 'package:basair/features/content/search_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/content/favourites_screen.dart';
import 'package:basair/features/content/fiqh_screen.dart';
import 'package:basair/features/content/fatwa_screen.dart';
import 'package:basair/features/content/glossary_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/content/topics_screen.dart';
import 'package:basair/features/content/sirah_screen.dart';
import 'package:basair/features/library/library_screen.dart' show GalleryScreen;
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/features/qisas/qisas_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/design.dart';

Future<void> _loadFonts() async {
  final home = Platform.environment['HOME'];
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '$home/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  final sym = FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
    ..addFont(Future.value(ByteData.sublistView(File(
      '$home/.pub-cache/hosted/pub.dev/material_symbols_icons-4.2960.0/lib/fonts/MaterialSymbolsOutlined.ttf',
    ).readAsBytesSync())));
  await sym.load();
  for (final e in <String, List<String>>{
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf'],
    'Tajawal': ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf'],
    'Alexandria': ['assets/fonts/Alexandria-400.ttf', 'assets/fonts/Alexandria-700.ttf'],
    'ArefRuqaa': ['assets/fonts/ArefRuqaa-Regular.ttf'],
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic-Regular.ttf'],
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
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await RecitersRepo.i.load();
    await SiteDaily.i.load();
    await EgyptReciters.i.load();
    await ContentRepo.i.load();
    await AdhkarRepo.i.load();
    QisasRepo.allowRemote = false;
    await QisasRepo.i.load();
    await SahabaData.load();
    await _loadFonts();
    // path_provider مش موجود في بيئة الاختبار — نرجّع مسار مؤقت.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
  });

  Future<void> shot(WidgetTester t, String name, bool dark, Widget screen,
      {Future<void> Function(WidgetTester)? after}) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(dark);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (c, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: screen,
      ),
    ));
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(milliseconds: 700));
    if (after != null) await after(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('inner/$name.png'));
  }

  for (final dark in [false, true]) {
    final tag = dark ? 'dark' : 'light';
    testWidgets('القرآن $tag', (t) => shot(t, 'quran_$tag', dark, const QuranScreen()));
    testWidgets('المكتبة $tag', (t) => shot(t, 'library_$tag', dark, const BooksScreen()));
    testWidgets('الأذكار $tag', (t) => shot(t, 'adhkar_$tag', dark, const AdhkarScreen()));
    testWidgets('الإعدادات $tag', (t) => shot(t, 'settings_$tag', dark, const SettingsScreen()));
    testWidgets('الحديث $tag', (t) => shot(t, 'hadith_$tag', dark, const HadithScreen()));
    testWidgets('المواقيت $tag', (t) => shot(t, 'salah_$tag', dark, const PrayerScreen()));
    testWidgets('الأقسام $tag', (t) => shot(t, 'sections_$tag', dark, const AllSectionsScreen()));
    testWidgets('الحكايات $tag', (t) => shot(t, 'stories_$tag', dark, const QisasAudioScreen()));
    testWidgets('الأنبياء $tag', (t) => shot(t, 'prophets_$tag', dark, const QisasKitabScreen()));
    testWidgets('الفقه $tag', (t) => shot(t, 'fiqh_$tag', dark, const FiqhScreen(
        title: 'فقه العبادات',
        needles: ['الطهارة', 'الصلاة', 'الصوم', 'الزكاة', 'الحج والعمرة', 'العبادات'])));
    testWidgets('المفضلة $tag', (t) async {
      SharedPreferences.setMockInitialValues({
        'favSurahs': ['1', '18', '36', '55', '67', '112'],
      });
      await shot(t, 'favourites_$tag', dark, const FavouritesScreen());
    });
    testWidgets('المفضلة فاضية $tag', (t) async {
      SharedPreferences.setMockInitialValues({});
      await shot(t, 'favourites_empty_$tag', dark, const FavouritesScreen());
    });
    testWidgets('المصحف $tag', (t) => shot(t, 'mushaf_$tag', dark, const SurahScreen(surahNumber: 18)));
    testWidgets('أسماء الله $tag', (t) => shot(t, 'names_$tag', dark, const NamesScreen()));
    testWidgets('السيرة $tag', (t) => shot(t, 'seerah_$tag', dark, const SeerahScreen()));
    testWidgets('الصور $tag', (t) => shot(t, 'gallery_$tag', dark, const GalleryScreen()));
    testWidgets('الصحابة $tag', (t) => shot(t, 'sahaba_$tag', dark, const SahabaScreen()));
    testWidgets('الفتاوى $tag', (t) => shot(t, 'fatwa_$tag', dark, const FatwaScreen()));
    testWidgets('المواضيع $tag', (t) => shot(t, 'topics_$tag', dark, const TopicsScreen()));
    testWidgets('المصطلحات $tag', (t) => shot(t, 'glossary_$tag', dark, const GlossaryScreen()));
    testWidgets('البحث $tag', (t) async {
      await shot(t, 'search_$tag', dark, const SearchScreen(),
          after: (t) async {
        await t.enterText(find.byType(TextField).first, 'الصبر');
        await t.pump(const Duration(milliseconds: 900));
        await t.pump(const Duration(milliseconds: 900));
      });
    });
  }
}
