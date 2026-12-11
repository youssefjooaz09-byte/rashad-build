import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/core/updater.dart';
import 'package:basair/theme/maab_widgets.dart' show MaabUpdatePrompt;
import 'package:basair/data/content.dart';
import 'package:basair/data/egypt_reciters.dart';
import 'package:basair/data/tajweed.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/quran/egypt_reciters_screen.dart';
import 'package:basair/features/tajweed/tajweed_screen.dart';
import 'package:basair/theme/maab_theme.dart';

const _pub = '/home/sandbox/.pub-cache/hosted/pub.dev';

Future<void> _loadFonts() async {
  final symbols = Directory(_pub)
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('material_symbols_icons'));
  final icons = FontLoader('packages/material_symbols_icons/MaterialSymbolsOutlined')
    ..addFont(Future.value(ByteData.sublistView(
        File('${symbols.path}/lib/fonts/MaterialSymbolsOutlined.ttf').readAsBytesSync())));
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

Future<void> _shot(WidgetTester t, Widget home, String name, {bool dark = false}) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  final state = await AppState.load();
  await t.pumpWidget(AppScope(
    state: state,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? MaabTheme.dark() : MaabTheme.light(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('round3/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await ContentRepo.i.load();
    await _loadFonts();
    await EgyptReciters.i.load();
    await Tajweed.i.load();
    final names = EgyptReciters.i.list.map((r) => r.name).toList();
    // ignore: avoid_print
    print('EGYPT_RECITERS=${names.length}: ${names.join(' | ')}');
  });

  testWidgets('library all', (t) async {
    await _shot(t, const LibraryScreen(), 'library_all');
  });

  testWidgets('library quran tab', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: MaabTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const LibraryScreen(),
      ),
    ));
    await t.pump();
    await t.tap(find.text('القرآن').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('round3/library_quran.png'));
  });

  testWidgets('egypt list', (t) async {
    await _shot(t, const EgyptRecitersScreen(), 'egypt_list');
  });

  testWidgets('tajweed', (t) async {
    await _shot(t, const TajweedScreen(), 'tajweed');
  });

  testWidgets('shasha3i tracks', (t) async {
    final r = EgyptReciters.i.list.firstWhere((x) => x.name == 'عبد الفتاح الشعشاعي');
    await _shot(t, EgyptReciterTracksScreen(reciter: r), 'tracks_shasha3i');
  });

  testWidgets('update dialog', (t) async {
    await _shot(
      t,
      Scaffold(
        body: Center(
          child: MaabUpdatePrompt(
            info: const UpdateInfo(version: '1.16.24', build: 74, url: kApkUrl),
            onDownload: () {},
            onLater: () {},
          ),
        ),
      ),
      'update_dialog',
    );
  });
}
