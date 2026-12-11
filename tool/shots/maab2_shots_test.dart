import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/quiz_bank.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/site_quran.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/sirah_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/home/home_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/features/home/sections_overview_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/media/stories_screen.dart' show StoriesScreen;
import 'package:basair/features/media/majalis_screen.dart' show MajalisScreen;
import 'package:basair/features/content/topics_screen.dart' show TopicsScreen;
import 'package:basair/features/content/glossary_screen.dart' show GlossaryScreen;
import 'package:basair/features/content/achievements_screen.dart' show AchievementsScreen;
import 'package:basair/features/content/new_muslim_screen.dart' show NewMuslimScreen;
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart' show RadioScreen;
import 'dart:io';

import 'package:basair/data/muezzin_catalog.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/features/qisas/qisas_screen.dart' show QisasAudioScreen, QisasAudioStoryScreen;
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/features/quran/mushaf_reader_screen.dart';
import 'package:basair/features/quran/site_reader_screen.dart';
import 'package:basair/features/quran/ayah_card_screen.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/adhan_screen.dart';
import 'package:basair/features/worship/duas_screen.dart';
import 'package:basair/features/worship/hijri_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/muezzin_screen.dart';
import 'package:basair/features/worship/qibla_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/maab_states.dart';
import 'package:basair/theme/maab_widgets.dart' show MaabNavBar;
import 'package:basair/features/content/search_screen.dart' show SearchScreen;
import 'package:basair/features/content/fatwa_screen.dart' show FatwaScreen;
import 'package:basair/features/content/favourites_screen.dart' show FavouritesScreen;
import 'package:basair/features/content/sahaba_screen.dart' show SahabaScreen;
import 'package:basair/features/content/fiqh_screen.dart' show FiqhScreen;
import 'package:basair/features/media/videos_screen.dart' show VideosScreen;
import 'package:basair/features/media/ibtihalat_screen.dart' show IbtihalatScreen;
import 'package:basair/features/worship/muezzin_screen.dart' show MuezzinScreen;
import 'package:basair/features/worship/prayer_settings_screen.dart' show PrayerSettingsScreen;
import 'package:basair/features/hadith/tafsir_screen.dart' show TafsirScreen;

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory(_pub)
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons =
      FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
        ..addFont(Future.value(ByteData.sublistView(
          File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf')
              .readAsBytesSync(),
        )));
  await icons.load();
  final mi = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
            '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync())));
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

final _screens = <String, Widget>{
  'home': const HomeScreen(),
  'shell': const Shell(),
  'overview': const SectionsOverviewScreen(),
  'all_sections': const AllSectionsScreen(),
  'settings': const SettingsScreen(),
  'quran': const QuranScreen(),
  'reader': const SurahScreen(surahNumber: 18),
  'mushaf': const MushafReaderScreen(),
  'prayer': const PrayerScreen(),
  'adhan': const AdhanScreen(),
  'adhkar': const AdhkarScreen(),
  'tasbih': const TasbihScreen(),
  'duas': const DuasScreen(),
  'hijri': const HijriScreen(),
  'qibla': const QiblaScreen(),
  'names': const NamesScreen(),
  'seerah': const SeerahScreen(),
  'qisas': const QisasKitabScreen(),
  'state_empty': const Scaffold(
    body: MaabStateView.empty(
      title: 'مفيش نتائج للبحث ده',
      message: 'جرّب كلمة تانية أو جزء منها.',
      icon: Symbols.search_off,
    ),
  ),
  'state_error': Scaffold(
    body: MaabStateView.retry(
      title: 'مش قادر أقرا مساحة التطبيق',
      message: 'حصلت مشكلة في قراءة التخزين.',
      onRetry: () {},
    ),
  ),
  'qisas_audio': const QisasAudioScreen(),
  'hadith': const HadithScreen(),
  'library': const LibraryScreen(),
  'stories': const StoriesScreen(),
  'majalis': const MajalisScreen(),
  'topics': const TopicsScreen(),
  'glossary': const GlossaryScreen(),
  'achievements': const AchievementsScreen(),
  'new_muslim': const NewMuslimScreen(),
  'search': const SearchScreen(),
  'fatwa': const FatwaScreen(),
  'favourites': const FavouritesScreen(),
  'sahaba': const SahabaScreen(),
  'fiqh': const FiqhScreen(title: 'فقه العبادات', needles: ['الطهارة', 'الصلاة', 'الصوم', 'الزكاة', 'الحج والعمرة', 'العبادات']),
  'videos': const VideosScreen(),
  'ibtihalat': const IbtihalatScreen(),
  'muezzin': const MuezzinScreen(),
  'prayer_settings': const PrayerSettingsScreen(),
  'tafsir': const TafsirScreen(),
  'ramadan': const RamadanScreen(),
  'site_index': const SiteQuranIndexScreen(),
  'site_reader': const SiteSurahReaderScreen(surah: 2),
  'ayah_card': const AyahCardScreen(surah: 2, ayah: 255),
  'quiz': const QuizScreen(),
  'radio': const RadioScreen(),
  'egypt': const EgyptRecitersScreen(),
  'egypt_tracks': EgyptReciterTracksScreen(reciter: EgyptReciter(name: 'محمد عمران', tracks: [EgyptTrack(title: 'سورة الواقعة', url: 'https://archive.org/download/x/y.mp3', bytes: 5242880, source: 'من نوادر وروائع تلاوات الشيخ محمد عمران')])),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await MushafData.i.load();
    SharedPreferences.setMockInitialValues({
      // لقطة السبحة بتورّي حلقة الهدف اليومي شغالة (٧٨ من ١٠٠).
      'tasbihGoal': 100,
      'tasbih': 78,
      'tasbihLog':
          jsonEncode({AppState.dayKey(DateTime.now()): 78}),
      // لقطة المسابقات بتورّي «جولتك السابقة» وأفضل نتيجة لكل باب.
      'quizPlayed': 4,
      'quizBest': 9,
      'quizLastCat': 'الأنبياء',
      'quizLastScore': 8,
      'quizLastTotal': 10,
      'quizBest:الأنبياء': 9,
      'quizBestTotal:الأنبياء': 10,
      'quizBest:السيرة النبوية': 7,
      'quizBestTotal:السيرة النبوية': 10,
    });
    // شاشة القبلة بتقرأ حساسات الجهاز، ومفيش حساسات في الاختبار: قنوات وهمية.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/sensors/method'),
        (call) async => null);
    for (final ch in <String>['accelerometer', 'magnetometer']) {
      messenger.setMockStreamHandler(
        EventChannel('dev.fluttercommunity.plus/sensors/$ch'),
        MockStreamHandler.inline(onListen: (args, sink) {}),
      );
    }
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await SahabaData.load();
    await AdhkarRepo.i.load();
    await RecitersRepo.i.load();
    await Daily.i.load();
    await QuizBank.i.load();
    await SiteQuran.i.load();
    await QisasRepo.i.load();
    await _loadFonts();
  });

  for (final dark in <bool>[false, true]) {
    _screens.forEach((name, screen) {
      testWidgets('$name ${dark ? 'dark' : 'light'}', (t) async {
        t.view.physicalSize = const Size(1080, 2400);
        t.view.devicePixelRatio = 3.0;
        addTearDown(t.view.reset);
        final state = await AppState.load();
        await t.pumpWidget(AppScope(
          state: state,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            builder: (context, child) =>
                Directionality(textDirection: TextDirection.rtl, child: child!),
            home: screen,
          ),
        ));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('maab2/${name}_${dark ? 'dark' : 'light'}.png'),
        );
      });
    });
  }

  // الخمس تابات السفلية: كل عنوان لازم يفتح الشاشة اللي جنبه.
  testWidgets('shell nav mapping light', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Shell(),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    int idx() => t.widget<IndexedStack>(find.byType(IndexedStack)).index!;
    Finder navText(String label) => find.descendant(
        of: find.byType(MaabNavBar), matching: find.text(label));
    for (final pair in <(String, int)>[
      ('القرآن', 1),
      ('الأذكار', 2),
      ('المكتبة', 3),
      ('الإعدادات', 4),
      ('الرئيسية', 0),
    ]) {
      await t.tap(navText(pair.$1).first);
      await t.pump();
      expect(idx(), pair.$2, reason: 'تاب ${pair.$1}');
    }
  });

  // شاشة صغيرة (٣٢٠ نقطة عرض): أي تجاوز أو نص مقطوع يفشل التست.
  for (final dark in <bool>[false, true]) {
    _screens.forEach((name, screen) {
      testWidgets('$name small ${dark ? 'dark' : 'light'}', (t) async {
        t.view.physicalSize = const Size(960, 1600);
        t.view.devicePixelRatio = 3.0;
        addTearDown(t.view.reset);
        final state = await AppState.load();
        await t.pumpWidget(AppScope(
          state: state,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            builder: (context, child) =>
                Directionality(textDirection: TextDirection.rtl, child: child!),
            home: screen,
          ),
        ));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(t.takeException(), isNull);
      });
    });
  }

  // أجزاء قصة إبراهيم بعد إضافة ٢٤-٣٩ (صوت من غير نص): نتأكد إن القايمة والعداد سليمين.
  testWidgets('qisas_ibrahim light', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final stories = await QisasRepo.i.load();
    final ibrahim = stories.firstWhere((s) => s.title.contains('إبراهيم'));
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: QisasAudioStoryScreen(story: ibrahim),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab2/qisas_ibrahim_light.png'),
    );
  });

  // كتالوج المؤذنين الحقيقي من الموقع (8 أصوات) على شاشة المكتبة.
  testWidgets('muezzin_live light', (t) async {
    final body = File('/tmp/muezzin_live.json').readAsStringSync();
    MuezzinCatalog.i.remote = MuezzinCatalog.parse(body);
    MuezzinCatalog.i.loaded = true;
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const MuezzinLibraryScreen(),
      ),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('maab2/muezzin_live_light.png'),
    );
  });
}
