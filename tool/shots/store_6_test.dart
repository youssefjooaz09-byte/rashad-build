import 'package:basair/core/app_state.dart';
import 'package:basair/core/clock.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/qisas/qisas_screen.dart';
import 'package:basair/data/qisas_repo.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/more/more_screens.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/settings/reminders_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/shell.dart';
import 'package:basair/features/worship/muezzin_screen.dart';
import 'package:basair/features/quran/reciters_screen.dart';
import 'package:basair/features/quran/ayah_player_screen.dart';
import 'package:basair/data/reciters_repo.dart';
import 'package:basair/data/ayah_timing.dart';
import 'package:basair/data/ayah_audio.dart';
import 'package:basair/features/quran/player.dart';
import 'package:basair/widgets/mini_player.dart';
import 'package:basair/features/worship/adhan_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/prayer_settings_screen.dart';
import 'package:basair/features/worship/place_picker.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/remote_lessons.dart';
import 'package:basair/features/circles/circles_screens.dart';
import 'package:basair/data/daily.dart';
import 'package:basair/data/adhkar_repo.dart';
import 'package:basair/theme/app_theme.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  bool dark = true,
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
    appNow = () => DateTime(2026, 12, 5, 21, 0);
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await Daily.i.load();
    await AdhkarRepo.i.load();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester tester, Widget w, String name) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await _app(w, dark: false));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(const AssetImage('assets/img/logo_green.png'), ctx);
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('store6/$name.png'),
    );
  }

  testWidgets('s1 home', (tester) async {
    await shot(tester, const Shell(), 's1_home');
  });
  testWidgets('s2 mushaf', (tester) async {
    await shot(tester, const SurahScreen(surahNumber: 2), 's2_mushaf');
  });
  testWidgets('s3 tilawat', (tester) async {
    await tester.runAsync(() => RecitersRepo.i.load());
    await shot(tester, const RecitersScreen(), 's3_tilawat');
  });
  testWidgets('s4 adhkar', (tester) async {
    await shot(tester, const AdhkarScreen(), 's4_adhkar');
  });
  testWidgets('s5 adhan', (tester) async {
    await shot(tester, const AdhanScreen(), 's5_adhan');
  });
  testWidgets('s6 settings', (tester) async {
    await shot(tester, const SettingsScreen(), 's6_settings');
  });
}
