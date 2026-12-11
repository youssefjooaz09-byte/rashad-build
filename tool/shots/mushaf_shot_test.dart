import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/quran_repo.dart';
import 'package:basair/data/tajweed.dart';
import 'package:basair/features/library/library_screen.dart';
import 'package:basair/features/tajweed/tajweed_screen.dart';
import 'package:basair/features/quran/mushaf_page.dart';
import 'package:basair/features/quran/mushaf_reader_screen.dart';
import 'package:basair/theme/app_theme.dart';
import 'package:basair/theme/design.dart';

Future<void> _loadFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File(
      '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytesSync())));
  await icons.load();
  for (final e in <String, List<String>>{
    'QuranMushaf': ['assets/fonts/AmiriQuran.ttf'],
    'PlexArabic': [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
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
    SharedPreferences.setMockInitialValues({});
    await QuranRepo.i.load();
    await MushafData.i.load();
    await Tajweed.i.load();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester t, String name, int page, {bool dark = false}) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(dark);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(6),
            child: Center(child: MushafPage(page: page)),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('mushaf/$name.png'),
    );
  }

  testWidgets('page 53 light', (t) => shot(t, 'page53_light', 53));
  testWidgets('page 53 dark', (t) => shot(t, 'page53_dark', 53, dark: true));
  testWidgets('page 50 light', (t) => shot(t, 'page50_light', 50));
  testWidgets('page 1 light', (t) => shot(t, 'page1_light', 1));
  testWidgets('page 77 light', (t) => shot(t, 'page77_light', 77));
  testWidgets('page 604 light', (t) => shot(t, 'page604_light', 604));

  Future<void> reader(WidgetTester t, String name, int page, {double drag = 0}) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(false);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: MushafReaderScreen(initialPage: page, autoScroll: false),
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));
    if (drag != 0) {
      await t.fling(find.byType(PageView), const Offset(-500, 0), 1200);
      await t.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('mushaf/$name.png'),
    );
  }

  testWidgets('reader fatiha', (t) => reader(t, 'reader_fatiha', 1));
  testWidgets('reader surah start', (t) => reader(t, 'reader_surah', 77));
  testWidgets('reader boundary', (t) => reader(t, 'reader_boundary', 48, drag: 900));

  Future<void> plain(WidgetTester t, String name, Widget w) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    D.apply(false);
    final state = await AppState.load();
    await t.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: w,
      ),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('mushaf/$name.png'));
  }

  testWidgets('library', (t) => plain(t, 'library', const LibraryScreen()));
  testWidgets('tajweed section', (t) => plain(t, 'tajweed_section', const TajweedScreen()));
  testWidgets('tajweed rule',
      (t) => plain(t, 'tajweed_rule', const TajweedRuleScreen(chapterIndex: 0, ruleIndex: 0)));
}
