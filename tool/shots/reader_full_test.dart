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

  Future<void> shot(
    WidgetTester t,
    String name,
    int page,
    Size logical,
  ) async {
    t.view.physicalSize = Size(logical.width * 3, logical.height * 3);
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
        home: MushafReaderScreen(initialPage: page),
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MushafReaderScreen),
      matchesGoldenFile('reader/$name.png'),
    );
  }

  testWidgets('390x844', (t) => shot(t, 'full_390x844', 53, const Size(390, 844)));
  testWidgets('412x915 tall', (t) => shot(t, 'full_412x915', 53, const Size(412, 915)));
  testWidgets('360x640 small', (t) => shot(t, 'full_360x640', 53, const Size(360, 640)));
}
