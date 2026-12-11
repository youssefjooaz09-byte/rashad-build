import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/content.dart';
import 'package:basair/data/extra_repo.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/content/sahaba_screen.dart';
import 'package:basair/features/content/names_screen.dart';
import 'package:basair/features/content/sirah_screen.dart';
import 'package:basair/features/hadith/hadith_screen.dart';
import 'package:basair/features/home/sections_overview_screen.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/more/all_sections_screen.dart';
import 'package:basair/features/qisas/qisas_kitab_screen.dart';
import 'package:basair/features/quran/quran_screen.dart';
import 'package:basair/features/quran/surah_screen.dart';
import 'package:basair/features/quiz/quiz_screen.dart';
import 'package:basair/features/ramadan/ramadan_screen.dart';
import 'package:basair/features/settings/settings_screen.dart';
import 'package:basair/features/worship/adhkar_screen.dart';
import 'package:basair/features/worship/adhan_screen.dart';
import 'package:basair/features/worship/duas_screen.dart';
import 'package:basair/features/worship/hijri_screen.dart';
import 'package:basair/features/worship/prayer_screen.dart';
import 'package:basair/features/worship/qibla_screen.dart';
import 'package:basair/features/worship/tasbih_screen.dart';
import 'package:basair/theme/app_theme.dart';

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
  }.entries) {
    final l = FontLoader(e.key);
    for (final p in e.value) {
      l.addFont(rootBundle.load(p));
    }
    await l.load();
  }
}

final _screens = <String, Widget>{
  'overview': const SectionsOverviewScreen(),
  'all_sections': const AllSectionsScreen(),
  'settings': const SettingsScreen(),
  'quran': const QuranScreen(),
  'reader': const SurahScreen(surahNumber: 18),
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
  'hadith': const HadithScreen(),
  'library': const LibraryScreen(),
  'ramadan': const RamadanScreen(),
  'quiz': const QuizScreen(),
};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await ExtraRepo.i.load();
    await SahabaData.load();
    await _loadFonts();
  });

  for (final dark in <bool>[false, true]) {
    _screens.forEach((name, screen) {
      if (!["names","tasbih","prayer"].contains(name)) return;
      testWidgets('$name ${dark ? 'dark' : 'light'}', (t) async {
        t.view.physicalSize = const Size(640, 1400);
        t.view.devicePixelRatio = 2.0;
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
          matchesGoldenFile('maab2/small_${name}_${dark ? 'dark' : 'light'}.png'),
        );
      });
    });
  }
}
