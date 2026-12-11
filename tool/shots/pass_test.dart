import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/shell.dart';
import 'package:basair/theme/app_theme.dart';

import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/live_streams.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/reciters_repo.dart';

import 'package:basair/features/act/act_screens.dart';
import 'package:basair/features/circles/circles_screens.dart';
import 'package:basair/features/content/achievements_screen.dart';
import 'package:basair/features/content/fatwa_screen.dart';
import 'package:basair/features/content/favourites_screen.dart';
import 'package:basair/features/content/glossary_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/new_muslim_screen.dart';
import 'package:basair/features/content/prophets_screen.dart';
import 'package:basair/features/content/search_screen.dart';
import 'package:basair/features/content/sirah_screen.dart';
import 'package:basair/features/content/topics_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/hadith/tafsir_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/live/live_screen.dart';
import 'package:basair/features/media/ibtihalat_screen.dart';
import 'package:basair/features/media/majalis_screen.dart';
import 'package:basair/features/media/stories_screen.dart';
import 'package:basair/features/media/videos_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart';
import 'package:basair/features/qisas/qisas_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quran/quran_search_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quran/record_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/features/quran/tasmee_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/settings/storage_screen.dart';
import 'package:basair/features/worship/adhan_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/duas_screen.dart';
import 'package:basair/features/worship/hijri_screen.dart';
import 'package:basair/features/worship/muezzin_screen.dart';
import 'package:basair/features/worship/place_picker.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/prayer_settings_screen.dart';
import 'package:basair/features/worship/qibla_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';

/// Loads the bundled fonts so the render shows real Arabic shaping.
Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
  for (final entry in <String, List<String>>{
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'QuranHafs': ['assets/fonts/UthmanicHafs.otf'],
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ],
    'Tajawal': [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

Future<Widget> _app(
  Widget home, {
  bool dark = false,
  Map<String, Object> seed = const {},
}) async {
  SharedPreferences.setMockInitialValues(seed);
  final state = await AppState.load();
  return AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // بلجن الحساسات مش موجود في بيئة الاختبار؛ بنعمله no-op عشان شاشة القبلة
    // ترندر بدل ما ترمي MissingPluginException.
    for (final name in <String>[
      'dev.fluttercommunity.plus/sensors/method',
      'dev.fluttercommunity.plus/sensors/accelerometer',
      'dev.fluttercommunity.plus/sensors/magnetometer',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async => null);
    }
    // بلجنات الملفات والتسجيل مش موجودة في بيئة الاختبار.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (call) async => call.method == 'hasPermission' ? true : null,
    );
    appNow = () => DateTime(2026, 12, 5, 21, 0);
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await Daily.i.load();
    await AdhkarRepo.i.load();
    await RecitersRepo.i.load();
    await QisasRepo.i.load();
    await ExtraRepo.i.load();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester tester, String name, Widget w,
      {bool dark = false, double scroll = 0, String? scrollTo, String? snack}) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(w, dark: dark));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(const AssetImage('assets/img/logo_green.png'), ctx);
    });
    await tester.pump(const Duration(seconds: 1));
    if (scrollTo != null) {
      await tester.scrollUntilVisible(
        find.text(scrollTo),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 400));
    } else if (scroll != 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
      await tester.pump(const Duration(milliseconds: 400));
    }
    if (snack != null) {
      final ctx = tester.element(find.byType(Scaffold).first);
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(snack)));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pass/$name.png'),
    );
  }

  // كل شاشات التطبيق: الاسم => باني الشاشة. كل واحدة بتتصوّر فاتح وغامق.
  final screens = <String, Widget Function()>{
    'home': () => const Shell(),
    'quran': () => const QuranScreen(),
    'mushaf': () => const SurahScreen(surahNumber: 2),
    'quran_search': () => const QuranSearchScreen(),
    'reciters': () => const RecitersScreen(),
    'reciter': () => ReciterScreen(reciter: RecitersRepo.i.list.first),
    'tasmee': () => const TasmeeScreen(),
    'record': () => const RecordScreen(),
    'adhkar': () => const AdhkarScreen(),
    'adhkar_category': () =>
        DhikrCategoryScreen(category: AdhkarRepo.i.categories.first),
    'duas': () => const DuasScreen(),
    'tasbih': () => const TasbihScreen(),
    'qibla': () => const QiblaScreen(),
    'prayer': () => const PrayerScreen(),
    'prayer_settings': () => const PrayerSettingsScreen(),
    'muezzin': () => const MuezzinScreen(),
    'muezzin_prayers': () => const Scaffold(body: SingleChildScrollView(child: MuezzinPrayersSection())),
    'muezzin_library': () => const MuezzinLibraryScreen(),
    'adhan': () => const AdhanScreen(),
    'hijri': () => const HijriScreen(),
    'place_picker': () => const PlacePickerScreen(),
    'khatm': () => const KhatmScreen(),
    'wird': () => const WirdScreen(),
    'journal': () => const JournalScreen(),
    'cards': () => const CardsScreen(),
    'live': () => const LiveScreen(),
    'live_player': () => LivePlayerScreen(stream: kLiveStreams.first),
    'library': () => const LibraryScreen(),
    'books': () => const BooksScreen(),
    'gallery': () => const GalleryScreen(),
    'all_sections': () => const AllSectionsScreen(),
    'radio': () => const RadioScreen(),
    'mosques': () => const MosquesScreen(),
    'shelf': () => const ShelfScreen(),
    'contact': () => const ContactScreen(),
    'share': () => const ShareScreen(),
    'hadith': () => const HadithScreen(),
    'tafsir': () => const TafsirScreen(),
    'tafsir_surah': () => const TafsirSurahScreen(surahNumber: 1),
    'names': () => const NamesScreen(),
    'seerah': () => const SeerahScreen(),
    'sahaba': () => const SahabaScreen(),
    'prophets': () => const ProphetsScreen(),
    'qisas': () => const QisasScreen(),
    'topics': () => const TopicsScreen(),
    'fatwa': () => const FatwaScreen(),
    'glossary': () => const GlossaryScreen(),
    'new_muslim': () => const NewMuslimScreen(),
    'achievements': () => const AchievementsScreen(),
    'favourites': () => const FavouritesScreen(),
    'search': () => const SearchScreen(),
    'quiz': () => const QuizScreen(),
    'ramadan': () => const RamadanScreen(),
    'stories': () => const StoriesScreen(),
    'videos': () => const VideosScreen(),
    'ibtihalat': () => const IbtihalatScreen(),
    'majalis': () => const MajalisScreen(),
    'qisas_audio': () => const QisasAudioScreen(),
    'scholars': () => const ScholarsScreen(),
    'lessons': () => const LessonsScreen(),
    'reminders': () => const RemindersScreen(),
    'settings': () => const SettingsScreen(),
    'storage': () => const StorageScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} light',
        (t) => shot(t, '${entry.key}_light', entry.value()));
    testWidgets('${entry.key} dark',
        (t) => shot(t, '${entry.key}_dark', entry.value(), dark: true));
  }

  // لقطات إضافية للتحقق من التفاصيل
  testWidgets('settings_scrolled light', (t) => shot(t, 'settings_scrolled_light',
      const SettingsScreen(), scrollTo: 'المصادر والإسناد'));
  testWidgets('home scrolled light',
      (t) => shot(t, 'home_scrolled_light', const Shell(), scroll: 620));
  testWidgets('home scrolled dark', (t) => shot(t, 'home_scrolled_dark',
      const Shell(), dark: true, scroll: 620));
}
