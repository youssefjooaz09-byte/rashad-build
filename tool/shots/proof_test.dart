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
import 'package:basair/features/quran/ayah_player_screen.dart';
import 'package:basair/data/ayah_timing.dart';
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
import 'package:basair/features/worship/worship_screen.dart';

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
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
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
    for (final name in <String>[
      'dev.fluttercommunity.plus/sensors/method',
      'dev.fluttercommunity.plus/sensors/accelerometer',
      'dev.fluttercommunity.plus/sensors/magnetometer',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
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
      {bool dark = false, double height = 1920}) async {
    tester.view.physicalSize = Size(1080, height);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(w, dark: dark));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(const AssetImage('assets/img/logo_green.png'), ctx);
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('proof/$name.png'),
    );
  }

  testWidgets('home light', (t) => shot(t, 'home_light', const Shell()));
  testWidgets('home dark',
      (t) => shot(t, 'home_dark', const Shell(), dark: true));
  testWidgets('surahs light', (t) => shot(t, 'surahs_light', const QuranScreen()));
  testWidgets('surah light',
      (t) => shot(t, 'surah_light', const SurahScreen(surahNumber: 2)));
  testWidgets('surah dark',
      (t) => shot(t, 'surah_dark', const SurahScreen(surahNumber: 2), dark: true));
  testWidgets('live light', (t) => shot(t, 'live_light', const LiveScreen()));
  testWidgets('live dark',
      (t) => shot(t, 'live_dark', const LiveScreen(), dark: true));
  testWidgets('settings light',
      (t) => shot(t, 'settings_light', const SettingsScreen()));
  testWidgets('settings dark',
      (t) => shot(t, 'settings_dark', const SettingsScreen(), dark: true));
  testWidgets('achievements light',
      (t) => shot(t, 'achievements_light', const AchievementsScreen()));
  testWidgets('tasbih light',
      (t) => shot(t, 'tasbih_light', const TasbihScreen()));

  Future<void> playerShot(WidgetTester t, String name,
      {bool dark = false}) async {
    final r = RecitersRepo.i.list.firstWhere((r) => r.key == 'yasser-dosari');
    final surah = QuranRepo.i.surah(1);
    final timings = AyahTiming.parse([
      for (final x in const [
        [1, 300, 3240],
        [2, 3240, 9280],
        [3, 9280, 15800],
        [4, 15800, 22160],
        [5, 22160, 29180],
        [6, 29180, 32140],
        [7, 32140, 46340],
      ])
        {'ayah': x[0], 'start_time': x[1], 'end_time': x[2]},
    ]);
    final pos = ValueNotifier(const Duration(seconds: 10));
    await shot(
      t,
      name,
      AyahPlayerScreen(
        reciter: r,
        surah: surah,
        timingsOverride: timings,
        positionOverride: pos,
        durationOverride: const Duration(seconds: 47),
      ),
      dark: dark,
      height: 1920,
    );
  }

  testWidgets('player light', (t) => playerShot(t, 'player_light'));
  testWidgets('player dark',
      (t) => playerShot(t, 'player_dark', dark: true));
}
