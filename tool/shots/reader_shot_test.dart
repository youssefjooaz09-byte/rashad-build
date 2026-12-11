import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:basair/core/app_state.dart';
import 'package:basair/data/quran_repo.dart';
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
    await _loadFonts();
  });

  Future<void> open(WidgetTester t, int page) async {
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
  }

  testWidgets('reader before turn', (t) async {
    await open(t, 3);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('reader/page_before.png'));
  });

  testWidgets('reader after one swipe', (t) async {
    await open(t, 3);
    await t.fling(find.byType(PageView), const Offset(400, 0), 1200);
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('reader/page_after.png'));
  });

  testWidgets('reader surah search', (t) async {
    await open(t, 3);
    await t.tap(find.byIcon(Icons.search));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'الكهف');
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('reader/surah_search.png'));
    await expectLater(find.byType(ListTile), matchesGoldenFile('reader/surah_search_tile.png'));
  });
}
